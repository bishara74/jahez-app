import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/models.dart';
import 'jahez_service.dart';
import 'ai_rules.dart';
import 'route_sim.dart';

/// In-memory stand-in for the Spring Boot API, so the deployed web demo keeps
/// working when the backend is asleep or unreachable. It mirrors the server's
/// rules: 10 points per ₪1, 100 points = ₪1 off, and the kitchen moves an
/// order one step every [step].
class DemoService implements JahezService {
  DemoService({this.step = const Duration(seconds: 8), this.drive = const Duration(seconds: 45)});

  final Duration step;
  final Duration drive;
  Map<String, dynamic>? _catalog;
  final List<_DemoOrder> _orders = [];
  int _seq = 1040;

  int _points = 1700;
  int _lifetime = 4100;
  late final List<LoyaltyEntry> _history = [
    _entry(1260, 'Order at Thalj Creamery', 'طلب من ثلج', 3),
    _entry(-2000, 'Redeemed: Free Main Dish', 'استبدال: طبق رئيسي مجاني', 8),
    _entry(-400, 'Redeemed: Free Arabic Coffee', 'استبدال: قهوة عربية مجانية', 15),
    _entry(1840, 'Family order at Taboon House', 'طلب عائلي من بيت الطابون', 21),
    _entry(1000, 'Welcome bonus', 'مكافأة ترحيبية', 40),
  ];

  static LoyaltyEntry _entry(int p, String en, String ar, int daysAgo) => LoyaltyEntry(
    points: p,
    reasonEn: en,
    reasonAr: ar,
    at: DateTime.now().subtract(Duration(days: daysAgo)),
  );

  TracedRoutes? _traced;

  Future<TracedRoutes> _streets() async => _traced ??= TracedRoutes(
    jsonDecode(await rootBundle.loadString('assets/demo/beit-jala.json')) as Map<String, dynamic>,
  );

  Future<Map<String, dynamic>> _load() async =>
      _catalog ??= jsonDecode(await rootBundle.loadString('assets/demo/catalog.json')) as Map<String, dynamic>;

  Future<List<T>> _list<T>(String key, T Function(Map<String, dynamic>) f) async =>
      ((await _load())[key] as List).map((e) => f(e as Map<String, dynamic>)).toList();

  @override
  Future<List<Brand>> brands() => _list('brands', Brand.fromJson);

  @override
  Future<List<MenuItem>> menu() => _list('menu', MenuItem.fromJson);

  @override
  Future<List<Branch>> branches() => _list('branches', Branch.fromJson);

  @override
  Future<List<Address>> addresses() => _list('addresses', Address.fromJson);

  @override
  Future<List<Reward>> rewards() => _list('rewards', Reward.fromJson);

  @override
  Future<LoyaltyAccount> loyalty(String customerId) async {
    const tiers = [('GREEN', 0), ('SILVER', 2000), ('GOLD', 5000)];
    var current = 0;
    for (var i = 0; i < tiers.length; i++) {
      if (_lifetime >= tiers[i].$2) current = i;
    }
    final next = current + 1 < tiers.length ? tiers[current + 1] : null;
    return LoyaltyAccount(
      customerName: 'Layla',
      points: _points,
      lifetimePoints: _lifetime,
      tier: tiers[current].$1,
      nextTier: next?.$1,
      pointsToNextTier: next == null ? 0 : next.$2 - _lifetime,
      tierProgress: next == null ? 1 : (_lifetime - tiers[current].$2) / (next.$2 - tiers[current].$2),
      history: List.unmodifiable(_history),
    );
  }

  void _add(int points, String en, String ar) {
    _points += points;
    if (points > 0) _lifetime += points;
    _history.insert(0, LoyaltyEntry(points: points, reasonEn: en, reasonAr: ar, at: DateTime.now()));
  }

  @override
  Future<LoyaltyAccount> redeem(String customerId, String rewardId) async {
    final reward = (await rewards()).firstWhere((r) => r.id == rewardId);
    if (_points < reward.cost) throw ApiException('Not enough points');
    _add(-reward.cost, 'Redeemed: ${reward.nameEn}', 'استبدال: ${reward.nameAr}');
    return loyalty(customerId);
  }

  @override
  Future<Order> placeOrder(
    String customerId,
    String branchId,
    List<CartLineRequest> lines,
    int redeemPoints, {
    Fulfillment fulfillment = Fulfillment.pickup,
    String? addressId,
    PaymentChoice payment = const PaymentChoice.cash(),
  }) async {
    final menuById = {for (final m in await menu()) m.id: m};
    final orderLines = [
      for (final l in lines)
        OrderLine(
          menuItemId: l.menuItemId,
          nameEn: menuById[l.menuItemId]!.nameEn,
          nameAr: menuById[l.menuItemId]!.nameAr,
          emoji: menuById[l.menuItemId]!.emoji,
          quantity: l.quantity,
          lineTotal: menuById[l.menuItemId]!.price * l.quantity,
        ),
    ];
    final delivery = fulfillment == Fulfillment.delivery;
    if (delivery && !(await addresses()).any((a) => a.id == addressId)) {
      throw ApiException('Delivery orders need a saved address');
    }
    final subtotal = orderLines.fold<double>(0, (s, l) => s + l.lineTotal);
    final discount = (redeemPoints ~/ 100).toDouble();
    if (discount > subtotal) throw ApiException('Discount is larger than the order');
    if (redeemPoints > _points) throw ApiException('Not enough points');
    final food = subtotal - discount;
    final fee = delivery ? 8.0 : 0.0;
    final card = payment.card;
    // Same test cards as the server: ...0002 is declined, ...9995 has no funds.
    if (card != null && (card.last4 == '0002' || card.last4 == '9995')) {
      throw ApiException(
        card.last4 == '0002'
            ? 'Your card was declined. Try another card or pay cash.'
            : 'Your card has insufficient funds.',
      );
    }
    final id = 'J-${++_seq}';
    if (redeemPoints > 0) _add(-redeemPoints, 'Discount on order $id', 'خصم على الطلب $id');
    final order = Order(
      id: id,
      branchId: branchId,
      fulfillment: fulfillment,
      addressId: delivery ? addressId : null,
      lines: orderLines,
      subtotal: subtotal,
      discount: discount,
      deliveryFee: fee,
      total: food + fee,
      pointsEarned: (food * 10).floor(),
      createdAt: DateTime.now(),
      status: OrderStatus.placed,
      paymentMethod: payment.method,
      paymentStatus: card != null ? PaymentStatus.paid : PaymentStatus.due,
      cardBrand: card?.brand,
      cardLast4: card?.last4,
    );
    _orders.insert(0, _DemoOrder(order, DateTime.now()));
    return order;
  }

  /// Payment follows the order like on the server: cash is paid on hand-over, card refunded on cancel.
  static Order _paid(Order o, OrderStatus status) {
    final pay = switch (status) {
      OrderStatus.cancelled => o.paymentStatus == PaymentStatus.paid ? PaymentStatus.refunded : PaymentStatus.voided,
      OrderStatus.delivered || OrderStatus.pickedUp => PaymentStatus.paid,
      _ => o.paymentStatus,
    };
    return o.copyWith(status: status, paymentStatus: pay);
  }

  @override
  Future<Order> confirmPayment(String id) async => _current(_find(id));

  _DemoOrder _find(String id) =>
      _orders.firstWhere((o) => o.order.id == id, orElse: () => throw ApiException('Order not found: $id'));

  /// Status follows elapsed time like the server's scheduler. Pickup orders wait at
  /// READY for the customer; delivery orders drive for [drive] and then arrive.
  Order _current(_DemoOrder d) {
    if (d.manual != null) return _paid(d.order, d.manual!);
    final elapsed = DateTime.now().difference(d.since);
    final OrderStatus status;
    if (elapsed < step) {
      status = OrderStatus.placed;
    } else if (elapsed < step * 2) {
      status = OrderStatus.preparing;
    } else if (!d.order.isDelivery) {
      status = OrderStatus.ready;
    } else if (elapsed < step * 2 + drive) {
      status = OrderStatus.outForDelivery;
    } else {
      status = OrderStatus.delivered;
      if (!d.credited) {
        d.credited = true;
        _add(d.order.pointsEarned, 'Order ${d.order.id}', 'الطلب ${d.order.id}');
      }
    }
    return _paid(d.order, status);
  }

  @override
  Future<Order> order(String id) async => _current(_find(id));

  @override
  Future<List<Order>> orders(String customerId) async => _orders.map(_current).toList();

  @override
  Future<DeliveryTracking> delivery(String orderId) async {
    final d = _find(orderId);
    final order = _current(d);
    if (!order.isDelivery) throw ApiException('Not a delivery order');
    final branch = (await branches()).firstWhere((b) => b.id == order.branchId);
    final address = (await addresses()).firstWhere((a) => a.id == order.addressId);
    final origin = branch.location;
    final destination = address.location;
    final streets = await _streets();
    final route =
        streets.route(order.branchId, order.addressId ?? '') ?? simulateRoute(origin, destination, order.id.hashCode);
    final driveStart = d.since.add(step * 2);
    final now = DateTime.now();
    final double progress;
    final int eta;
    switch (order.status) {
      case OrderStatus.outForDelivery:
        progress = (now.difference(driveStart).inMilliseconds / drive.inMilliseconds).clamp(0.0, 1.0);
        eta = (driveStart.add(drive).difference(now).inSeconds).clamp(0, 1 << 30);
      case OrderStatus.delivered:
        progress = 1;
        eta = 0;
      case OrderStatus.cancelled:
        progress = 0;
        eta = 0;
      default:
        progress = 0;
        eta = driveStart.add(drive).difference(now).inSeconds.clamp(0, 1 << 30);
    }
    final (position, heading) = pointAlong(route, progress);
    const drivers = [
      Driver(nameEn: 'Omar', nameAr: 'عمر', vehicleEn: 'Scooter', vehicleAr: 'سكوتر', plate: 'J-482', rating: 4.9),
      Driver(nameEn: 'Rami', nameAr: 'رامي', vehicleEn: 'Scooter', vehicleAr: 'سكوتر', plate: 'J-317', rating: 4.8),
      Driver(nameEn: 'Yousef', nameAr: 'يوسف', vehicleEn: 'Car', vehicleAr: 'سيارة', plate: 'J-905', rating: 4.9),
    ];
    final driver = drivers[order.id.hashCode % drivers.length];
    final street = streets.street(order.branchId, order.addressId ?? '', progress);
    return DeliveryTracking(
      status: order.status,
      driver: driver,
      origin: origin,
      destination: destination,
      route: route,
      position: position,
      heading: heading,
      progress: progress,
      etaSeconds: eta,
      street: street,
      update: AiRules.driverUpdate(order.status, progress, driver, branch, address, street),
    );
  }

  @override
  Future<Order> pickUp(String id) async {
    final d = _find(id);
    final current = _current(d);
    if (current.isDelivery || current.status != OrderStatus.ready) {
      throw ApiException('Order is not ready for pickup');
    }
    d.manual = OrderStatus.pickedUp;
    _add(d.order.pointsEarned, 'Order $id', 'الطلب $id');
    return _current(d);
  }

  @override
  Future<Order> cancel(String id) async {
    final d = _find(id);
    if (_current(d).status != OrderStatus.placed) throw ApiException('Only new orders can be cancelled');
    d.manual = OrderStatus.cancelled;
    final refund = (d.order.discount * 100).round();
    if (refund > 0) _add(refund, 'Refund for $id', 'استرداد للطلب $id');
    return _current(d);
  }

  @override
  Future<AiStatus> aiStatus() async => const AiStatus(enabled: false);

  @override
  Future<ChatReply> aiChat(List<ChatMessage> messages, String locale) async {
    final last = messages.lastWhere((m) => m.fromUser, orElse: () => const ChatMessage('user', ''));
    if (last.text.trim().isEmpty) {
      return ChatReply(
        text: locale == 'ar' ? 'أهلين! شو نفسك تاكل اليوم؟' : 'Ahlan! What are you in the mood for?',
        items: const [],
        source: 'rules',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 500)); // feels like a reply, not a lookup
    return AiRules.chat(await menu(), last.text, locale);
  }

  @override
  Future<Picks> aiPicks(String customerId, int hour) async => AiRules.picks(hour, await orders(customerId));
}

class _DemoOrder {
  _DemoOrder(this.order, this.since);
  final Order order;
  final DateTime since;
  OrderStatus? manual;
  bool credited = false;
}
