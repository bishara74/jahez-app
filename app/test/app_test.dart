import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jahez_app/data/auth/auth_session.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:jahez_app/data/models/models.dart';
import 'package:jahez_app/data/repositories/jahez_repository.dart';
import 'package:jahez_app/data/services/ai_rules.dart';
import 'package:jahez_app/data/services/demo_service.dart';
import 'package:jahez_app/main.dart';
import 'package:jahez_app/ui/cart/cart_model.dart';
import 'package:jahez_app/ui/core/app_settings.dart';

void main() {
  group('DemoService', () {
    test('order moves through the kitchen and pickup earns points', () async {
      final demo = DemoService(step: const Duration(milliseconds: 40));
      final before = (await demo.loyalty('demo')).points;
      final order = await demo.placeOrder('demo', 'rmh-center', const [CartLineRequest('zt-latte', 2)], 100);
      expect(order.total, 31);
      expect(order.pointsEarned, 310);
      expect((await demo.order(order.id)).status, OrderStatus.placed);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect((await demo.order(order.id)).status, OrderStatus.ready);
      await demo.pickUp(order.id);
      expect((await demo.loyalty('demo')).points, before - 100 + 310);
    });
  });

  group('DemoService cancel', () {
    test('gives points back without counting them as newly earned', () async {
      final demo = DemoService();
      final before = await demo.loyalty('demo');
      final order = await demo.placeOrder('demo', 'rmh-center', const [CartLineRequest('zt-latte', 2)], 300);
      expect((await demo.loyalty('demo')).points, before.points - 300);
      expect((await demo.cancel(order.id)).status, OrderStatus.cancelled);
      final after = await demo.loyalty('demo');
      expect(after.points, before.points);
      expect(after.lifetimePoints, before.lifetimePoints);
    });
  });

  group('DemoService delivery', () {
    test('driver drives the route and delivery credits points', () async {
      final demo = DemoService(step: const Duration(milliseconds: 30), drive: const Duration(milliseconds: 120));
      final before = (await demo.loyalty('demo')).points;
      final order = await demo.placeOrder(
        'demo',
        'bjl-old',
        const [CartLineRequest('tb-falafel', 1)],
        0,
        fulfillment: Fulfillment.delivery,
        addressId: 'home',
      );
      expect(order.deliveryFee, 8);
      expect(order.total, 30);
      expect(order.pointsEarned, 220);

      final start = await demo.delivery(order.id);
      expect(start.progress, 0);
      expect(start.position, start.origin);
      expect(start.route.last, start.destination);
      // Beit Jala routes follow real streets traced from OpenStreetMap.
      expect(start.route.length, greaterThan(50));
      expect(start.street?.en, 'Old Town lanes');

      await Future<void>.delayed(const Duration(milliseconds: 120));
      final mid = await demo.delivery(order.id);
      expect(mid.status, OrderStatus.outForDelivery);
      expect(mid.progress, inExclusiveRange(0, 1));

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect((await demo.order(order.id)).status, OrderStatus.delivered);
      expect((await demo.loyalty('demo')).points, before + 220);
    });
  });

  group('Assistant rules (offline demo)', () {
    test('finds something sweet within budget, in English and Arabic digits', () async {
      final menu = await DemoService().menu();
      for (final ask in ['something sweet under ₪20', 'إشي حلو بأقل من ٢٠ شيكل']) {
        final reply = AiRules.chat(menu, ask, 'en');
        expect(reply.items, isNotEmpty, reason: ask);
        final total = reply.items.fold<double>(
          0,
          (s, l) => s + menu.firstWhere((m) => m.id == l.menuItemId).price * l.quantity,
        );
        expect(total, lessThanOrEqualTo(20), reason: ask);
      }
    });

    test('demo chat answers in Arabic and picks follow the clock', () async {
      final demo = DemoService();
      final reply = await demo.aiChat(const [ChatMessage('user', 'غدا لـ2 أشخاص بحدود 70 شيكل')], 'ar');
      expect(reply.text, contains('₪'));
      expect(reply.items.every((l) => l.quantity == 2), isTrue);
      final picks = await demo.aiPicks('demo', 8);
      expect(picks.items.map((p) => p.menuItemId), contains('zt-qahwa'));
    });
  });

  group('CartModel', () {
    test('caps redeemable points by balance and subtotal', () {
      final cart = CartModel()
        ..add(
          const MenuItem(
            id: 'x',
            brandId: 'b',
            category: 'c',
            nameEn: 'X',
            nameAr: 'X',
            descriptionEn: '',
            descriptionAr: '',
            price: 12,
            emoji: '🍋',
            calories: 1,
            popular: false,
          ),
        );
      expect(cart.maxRedeemable(5000), 1200);
      expect(cart.maxRedeemable(450), 400);
    });
  });

  Widget app(AuthSession session, JahezRepository repo) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppSettings()),
      ChangeNotifierProvider(create: (_) => CartModel()),
      ChangeNotifierProvider.value(value: session),
      ChangeNotifierProvider.value(value: repo),
    ],
    child: const JahezApp(),
  );

  testWidgets('menu renders in English and switches to Arabic RTL', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    final session = AuthSession('http://test', offline: true);
    final repo = JahezRepository(api: DemoService(), demo: DemoService(), session: session, forceDemo: true);
    await tester.pumpWidget(app(session, repo));
    await tester.runAsync(session.restore);
    for (var i = 0; i < 20 && repo.state != LoadState.ready; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    }
    await tester.pump(const Duration(seconds: 2));
    // Brand names are always on screen (the picks above the menu change with the time of day).
    expect(find.text('Taboon House'), findsWidgets);
    expect(find.text('L'), findsOneWidget); // Layla's avatar opens the account page
    await tester.tap(find.byTooltip('العربية')); // the language button (an icon on narrow screens)
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('بيت الطابون'), findsWidgets);
    expect(Directionality.of(tester.element(find.text('بيت الطابون').first)), TextDirection.rtl);
  });

  testWidgets('signed-out visitors see the welcome screen with a one-tap guest demo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/auth/config')) return http.Response('{"googleClientId":null}', 200);
      return http.Response('{"error":"Wrong email or password."}', 401);
    });
    final session = AuthSession('http://test', client: client);
    final repo = JahezRepository(api: DemoService(), demo: DemoService(), session: session, forceDemo: true);
    await tester.pumpWidget(app(session, repo));
    await tester.runAsync(session.restore);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Try it as a guest'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextFormField).at(0), 'sami@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Wrong email or password.'), findsOneWidget);
    expect(session.signedIn, isFalse);
  });

  test('dates use the same 0-9 digits as prices', () {
    expect(westernDigits('٢٢ ديسمبر، ١٢:٣٥'), '22 ديسمبر، 12:35');
  });

  test('the chosen language is remembered on this device', () async {
    SharedPreferences.setMockInitialValues({});
    final first = AppSettings();
    await Future<void>.delayed(Duration.zero);
    first.toggleLanguage();
    await Future<void>.delayed(Duration.zero);

    final next = AppSettings();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(next.locale.languageCode, 'ar');
  });
}
