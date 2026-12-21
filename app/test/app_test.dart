import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sumac_app/data/models/models.dart';
import 'package:sumac_app/data/repositories/sumac_repository.dart';
import 'package:sumac_app/data/services/demo_service.dart';
import 'package:sumac_app/main.dart';
import 'package:sumac_app/ui/cart/cart_model.dart';
import 'package:sumac_app/ui/core/app_settings.dart';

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

  group('CartModel', () {
    test('caps redeemable points by balance and subtotal', () {
      final cart = CartModel()
        ..add(const MenuItem(
          id: 'x', brandId: 'b', category: 'c', nameEn: 'X', nameAr: 'X', descriptionEn: '', descriptionAr: '',
          price: 12, emoji: '🍋', calories: 1, popular: false,
        ));
      expect(cart.maxRedeemable(5000), 1200);
      expect(cart.maxRedeemable(450), 400);
    });
  });

  testWidgets('menu renders in English and switches to Arabic RTL', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    final repo = SumacRepository(api: DemoService(), demo: DemoService(), forceDemo: true);
    await tester.runAsync(repo.load);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider(create: (_) => AppSettings()),
      ChangeNotifierProvider(create: (_) => CartModel()),
      ChangeNotifierProvider.value(value: repo),
    ], child: const SumacApp()));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Musakhan Roll'), findsOneWidget);
    await tester.tap(find.text('العربية'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('مسخن رول'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('مسخن رول'))), TextDirection.rtl);
  });
}
