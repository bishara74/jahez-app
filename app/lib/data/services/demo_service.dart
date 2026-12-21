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

  void _add(int points, String en, String ar, {bool refund = false}) {
    _points += points;
    // Refunded points were earned before, so they don't move the tier.
    if (points > 0 && !refund) _lifetime += points;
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
    String? promoCode,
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
    var food = subtotal - discount;
    final fee = delivery ? 8.0 : 0.0;
    final promo = promoCode == null || promoCode.isEmpty ? null : _quote(promoCode, subtotal, food, fulfillment, fee);
    if (promo != null) food -= promo.foodPart;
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
      total: food + fee - (promo == null ? 0 : promo.quote.discount - promo.foodPart),
      pointsEarned: (food * 10).floor(),
      promoCode: promo?.quote.code,
      promoDiscount: promo?.quote.discount ?? 0,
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

  // Promo codes, ratings and the inbox, with the same rules as the server.
  static const _promos = [
    (
      code: 'AHLAN15',
      en: '15% off your first order',
      ar: 'خصم 15% على طلبك الأول',
      percent: 15,
      amount: 0.0,
      freeDelivery: false,
      min: 0.0,
      first: true,
      uses: 1,
    ),
    (
      code: 'BEITJALA5',
      en: '₪5 off orders over ₪40',
      ar: 'خصم 5 شيكل على الطلبات فوق 40 شيكل',
      percent: 0,
      amount: 5.0,
      freeDelivery: false,
      min: 40.0,
      first: false,
      uses: 3,
    ),
    (
      code: 'FREEDELIVERY',
      en: 'Free delivery on any order',
      ar: 'توصيل مجاني لأي طلب',
      percent: 0,
      amount: 0.0,
      freeDelivery: true,
      min: 0.0,
      first: false,
      uses: 2,
    ),
  ];

  final Map<String, int> _ratings = {};
  final Set<String> _read = {};
  final DateTime _openedAt = DateTime.now();

  ({PromoQuote quote, double foodPart}) _quote(
    String raw,
    double subtotal,
    double food,
    Fulfillment fulfillment,
    double fee,
  ) {
    final code = raw.trim().toUpperCase();
    final p = _promos.where((p) => p.code == code).firstOrNull;
    if (p == null) throw ApiException("That code isn't valid.");
    if (subtotal < p.min) throw ApiException('$code needs an order of at least ₪${p.min.toStringAsFixed(0)}.');
    final live = _orders.map(_current).where((o) => o.status != OrderStatus.cancelled);
    if (p.first && live.isNotEmpty) throw ApiException('$code is for your first order.');
    if (live.where((o) => o.promoCode == code).length >= p.uses) throw ApiException("You've already used $code.");
    var feePart = 0.0;
    if (p.freeDelivery) {
      if (fulfillment != Fulfillment.delivery) throw ApiException('$code is for delivery orders.');
      feePart = fee;
    }
    final foodPart = ((food * p.percent / 100 + p.amount).clamp(0, food) * 100).roundToDouble() / 100;
    return (
      quote: PromoQuote(
        code: code,
        discount: foodPart + feePart,
        foodPart: foodPart,
        descriptionEn: p.en,
        descriptionAr: p.ar,
      ),
      foodPart: foodPart,
    );
  }

  @override
  Future<List<PromoOffer>> promoOffers() async => [
    for (final p in _promos) PromoOffer(code: p.code, descriptionEn: p.en, descriptionAr: p.ar),
  ];

  @override
  Future<PromoQuote> checkPromo(String code, double subtotal, int redeemPoints, Fulfillment fulfillment) async =>
      _quote(
        code,
        subtotal,
        subtotal - redeemPoints ~/ 100,
        fulfillment,
        fulfillment == Fulfillment.delivery ? 8 : 0,
      ).quote;

  @override
  Future<Map<String, ItemRating>> itemRatings() async {
    final mine = <String, List<int>>{};
    for (final d in _orders) {
      final stars = _ratings[d.order.id];
      if (stars == null) continue;
      for (final l in d.order.lines) {
        mine.putIfAbsent(l.menuItemId, () => []).add(stars);
      }
    }
    return {
      for (final m in await menu())
        m.id: () {
          final h = m.id.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) % 1000);
          final seedCount = 40 + h % 260;
          final seedAvg = 4.3 + (h % 7) / 10 + (m.popular ? 0.1 : 0);
          final r = mine[m.id] ?? const [];
          final avg = (seedAvg * seedCount + r.fold<int>(0, (a, b) => a + b)) / (seedCount + r.length);
          return ItemRating((avg.clamp(0, 5) * 10).roundToDouble() / 10, seedCount + r.length);
        }(),
    };
  }

  @override
  Future<void> rate(String orderId, int stars, String? comment) async {
    final o = _current(_find(orderId));
    if (o.status != OrderStatus.delivered && o.status != OrderStatus.pickedUp) {
      throw ApiException('You can rate an order once you have it.');
    }
    if (_ratings.containsKey(orderId)) throw ApiException('You already rated this order.');
    _ratings[orderId] = stars.clamp(1, 5);
  }

  @override
  Future<List<InboxNote>> inbox() async {
    InboxNote note(String id, String kind, DateTime at, String tEn, String tAr, String bEn, String bAr, [String? o]) =>
        InboxNote(
          id: id,
          kind: kind,
          titleEn: tEn,
          titleAr: tAr,
          bodyEn: bEn,
          bodyAr: bAr,
          orderId: o,
          read: _read.contains(id),
          createdAt: at,
        );
    final notes = <InboxNote>[
      note(
        'welcome',
        'offer',
        _openedAt,
        'Ahlan Layla!',
        'أهلًا ليلى!',
        'Use AHLAN15 for 15% off your first order, or FREEDELIVERY for free delivery.',
        'استخدم AHLAN15 لخصم 15% على طلبك الأول، أو FREEDELIVERY لتوصيل مجاني.',
      ),
    ];
    for (final d in _orders) {
      final o = _current(d);
      final id = o.id;
      final reached = <OrderStatus>{
        if (o.status != OrderStatus.placed && o.status != OrderStatus.cancelled) OrderStatus.preparing,
        if (!o.isDelivery && const [OrderStatus.ready, OrderStatus.pickedUp].contains(o.status)) OrderStatus.ready,
        if (const [OrderStatus.outForDelivery, OrderStatus.delivered].contains(o.status)) OrderStatus.outForDelivery,
        if (o.status == OrderStatus.delivered || o.status == OrderStatus.pickedUp) OrderStatus.delivered,
        if (o.status == OrderStatus.cancelled) OrderStatus.cancelled,
      };
      DateTime at(int steps) => d.since.add(step * steps);
      for (final s in reached) {
        final key = '$id-${s.name}';
        notes.add(switch (s) {
          OrderStatus.preparing => note(
            key,
            'order',
            at(1),
            'Order $id is being prepared',
            'طلبك $id قيد التحضير',
            'The kitchen started on your order.',
            'بدأ المطبخ بتحضير طلبك.',
            id,
          ),
          OrderStatus.ready => note(
            key,
            'order',
            at(2),
            'Order $id is ready',
            'طلبك $id جاهز',
            'Show this order at the counter to collect it.',
            'أظهر هذا الطلب عند الكاونتر لاستلامه.',
            id,
          ),
          OrderStatus.outForDelivery => note(
            key,
            'order',
            at(2),
            'Order $id is on the way',
            'طلبك $id في الطريق',
            'Follow your driver live on the map.',
            'تابع السائق مباشرة على الخريطة.',
            id,
          ),
          OrderStatus.cancelled => note(
            key,
            'order',
            d.since,
            'Order $id was cancelled',
            'أُلغي الطلب $id',
            'Any points or card payment have been returned.',
            'أُعيدت النقاط أو المبلغ المدفوع بالبطاقة.',
            id,
          ),
          _ => note(
            key,
            'order',
            o.isDelivery ? at(2).add(drive) : DateTime.now(),
            'Enjoy your order',
            'بالهنا والشفا',
            'You earned ${o.pointsEarned} points. Tap to rate it.',
            'ربحت ${o.pointsEarned} نقطة. اضغط لتقييم الطلب.',
            id,
          ),
        });
      }
    }
    // Stable times for picked-up notes so they don't jump to "now" on every refresh.
    for (final n in notes) {
      _seen.putIfAbsent(n.id, () => n.createdAt);
    }
    return [
      for (final n in notes)
        InboxNote(
          id: n.id,
          kind: n.kind,
          titleEn: n.titleEn,
          titleAr: n.titleAr,
          bodyEn: n.bodyEn,
          bodyAr: n.bodyAr,
          orderId: n.orderId,
          read: n.read,
          createdAt: _seen[n.id]!,
        ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  final Map<String, DateTime> _seen = {};

  @override
  Future<void> markInboxRead() async => _read.addAll((await inbox()).map((n) => n.id));

  @override
  Future<Order> confirmPayment(String id) async => _current(_find(id));

  _DemoOrder _find(String id) =>
      _orders.firstWhere((o) => o.order.id == id, orElse: () => throw ApiException('Order not found: $id'));

  /// Status follows elapsed time like the server's scheduler. Pickup orders wait at
  /// READY for the customer; delivery orders drive for [drive] and then arrive.
  Order _current(_DemoOrder d) {
    final rated = _ratings[d.order.id];
    if (rated != null && d.order.rating != rated) d.order = d.order.copyWith(rating: rated);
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
    if (refund > 0) _add(refund, 'Refund for $id', 'استرداد للطلب $id', refund: true);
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
  Order order;
  final DateTime since;
  OrderStatus? manual;
  bool credited = false;
}
