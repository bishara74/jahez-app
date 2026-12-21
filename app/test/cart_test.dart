import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jahez_app/data/auth/auth_session.dart';
import 'package:jahez_app/data/models/models.dart';
import 'package:jahez_app/data/repositories/jahez_repository.dart';
import 'package:jahez_app/data/services/demo_service.dart';
import 'package:jahez_app/data/services/jahez_service.dart';
import 'package:jahez_app/l10n/app_localizations.dart';
import 'package:jahez_app/ui/cart/card_sheet.dart';
import 'package:jahez_app/ui/cart/cart_model.dart';
import 'package:jahez_app/ui/cart/promo_field.dart';
import 'package:jahez_app/ui/core/app_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

MenuItem dish(String id, double price) => MenuItem(
  id: id,
  brandId: 'b',
  category: 'c',
  nameEn: id,
  nameAr: id,
  descriptionEn: '',
  descriptionAr: '',
  price: price,
  emoji: '🍋',
  calories: 1,
  popular: false,
);

/// Answers promo checks when the test says so.
class _SlowPromos extends DemoService {
  final asked = <(double, Completer<PromoQuote>)>[];
  @override
  Future<PromoQuote> checkPromo(String code, double subtotal, int redeemPoints, Fulfillment fulfillment) {
    final c = Completer<PromoQuote>();
    asked.add((subtotal, c));
    return c.future;
  }
}

PromoQuote quote(double off) =>
    PromoQuote(code: 'AHLAN15', discount: off, foodPart: off, descriptionEn: 'Off', descriptionAr: 'خصم');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('bag', () {
    test('holds at most 20 of one dish, like the server', () {
      final cart = CartModel()..add(dish('x', 10), 15);
      cart.add(dish('x', 10), 15);
      expect(cart.count, 20);
      cart.setQuantity(cart.lines.single, 50);
      expect(cart.count, 20);
    });

    test('totals include points, delivery and a promo; points are earned on food only', () {
      final cart = CartModel()
        ..add(dish('x', 50), 2)
        ..setRedeem(1000)
        ..setFulfillment(Fulfillment.delivery)
        ..setPromo('AHLAN15', quote(15));
      expect(cart.total, 100 - 10 + 8 - 15);
      expect(cart.pointsToEarn, 750);
    });

    test('fewer dishes lower the points being spent', () {
      final cart = CartModel()
        ..add(dish('x', 10), 3)
        ..setRedeem(3000);
      cart.setQuantity(cart.lines.single, 1);
      expect(cart.redeemPoints, 1000);
      cart.setQuantity(cart.lines.single, 0);
      expect(cart.isEmpty, isTrue);
      expect(cart.redeemPoints, 0);
    });

    test('bag, choices and saved card are gone once that person signs out', () async {
      final session = AuthSession('http://test', offline: true);
      final cart = CartModel(session: session);
      await session.restore();
      cart.add(dish('x', 10));
      expect(cart.count, 1, reason: 'signing in keeps the bag');
      cart
        ..setFulfillment(Fulfillment.delivery)
        ..setAddress('work');
      await cart.saveCard(const SavedCard(brand: 'visa', last4: '4242', token: 'tok_visa_4242'));
      expect(cart.payment.toJson()['method'], 'CARD');

      await session.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(cart.isEmpty, isTrue);
      expect(cart.card, isNull);
      expect(cart.payByCard, isFalse);
      expect(cart.addressId, isNull);
      expect(cart.fulfillment, Fulfillment.pickup);
      expect((await SharedPreferences.getInstance()).getString('jahez.card'), isNull);
    });
  });

  group('card form', () {
    test('checks numbers the way banks do', () {
      expect(luhnValid('4242424242424242'), isTrue);
      expect(luhnValid('4242424242424241'), isFalse);
      expect(luhnValid('42'), isFalse);
      expect(cardBrand('4000'), 'visa');
      expect(cardBrand('5555'), 'mastercard');
      expect(cardBrand('3782'), 'amex');
      expect(cardBrand('6011'), 'card');
    });

    testWidgets('explains bad input and returns only a token and last four', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 900));
      SavedCard? saved;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (c) =>
                  TextButton(onPressed: () async => saved = await showCardSheet(c), child: const Text('go')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '4242424242424241');
      await tester.enterText(fields.at(1), '0120');
      await tester.enterText(fields.at(2), '1');
      await tester.tap(find.text('Save card'));
      await tester.pumpAndSettle();
      expect(find.text('Check the card number'), findsOneWidget);
      expect(find.text('Check the expiry date'), findsOneWidget);
      expect(find.text('Check the security code'), findsOneWidget);

      await tester.tap(find.text('Fill in a test card'));
      await tester.tap(find.text('Save card'));
      await tester.pumpAndSettle();
      expect(saved!.toJson(), {'brand': 'visa', 'last4': '4242', 'token': 'tok_visa_4242'});
    });
  });

  group('promo field', () {
    Future<(CartModel, _SlowPromos)> pump(WidgetTester tester) async {
      final api = _SlowPromos();
      final cart = CartModel()..add(dish('x', 50));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AppSettings()),
            ChangeNotifierProvider(
              create: (_) => JahezRepository(api: api, demo: api),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ListenableBuilder(
                listenable: cart,
                builder: (_, _) => PromoField(cart: cart),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add a promo code'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'ahlan15');
      await tester.tap(find.text('Apply'));
      await tester.pump();
      return (cart, api);
    }

    testWidgets('applies, is checked again when the bag changes, and ignores the older answer', (tester) async {
      final (cart, api) = await pump(tester);
      api.asked[0].$2.complete(quote(7.5));
      await tester.pumpAndSettle();
      expect(cart.promoDiscount, 7.5);
      expect(find.text('AHLAN15'), findsOneWidget);

      cart.setQuantity(cart.lines.single, 2);
      cart.setQuantity(cart.lines.single, 3);
      expect([for (final a in api.asked) a.$1], [50, 100, 150]);
      api.asked[2].$2.complete(quote(22.5));
      await tester.pumpAndSettle();
      api.asked[1].$2.complete(quote(15)); // the slow, older one
      await tester.pumpAndSettle();
      expect(cart.promoDiscount, 22.5);
    });

    testWidgets('a bag changed during the first check gets a fresh quote', (tester) async {
      final (cart, api) = await pump(tester);
      cart.setQuantity(cart.lines.single, 2);
      api.asked[0].$2.complete(quote(7.5));
      await tester.pump();
      expect(cart.promo, isNull);
      expect(api.asked.last.$1, 100);
      api.asked.last.$2.complete(quote(15));
      await tester.pumpAndSettle();
      expect(cart.promoDiscount, 15);
    });

    testWidgets('says why a code does not work, and takes one off that stopped applying', (tester) async {
      final (cart, api) = await pump(tester);
      api.asked[0].$2.complete(quote(7.5));
      await tester.pumpAndSettle();
      cart.setQuantity(cart.lines.single, 2);
      api.asked[1].$2.completeError(ApiException('Spend ₪30 or more to use this code.'));
      await tester.pumpAndSettle();
      expect(cart.promo, isNull);
      expect(find.text('Spend ₪30 or more to use this code.'), findsOneWidget);
    });
  });
}
