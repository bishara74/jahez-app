/// Data models that mirror the Spring Boot API's JSON.
library;

double _num(dynamic v) => (v as num).toDouble();

class Brand {
  const Brand({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.taglineEn,
    required this.taglineAr,
    required this.color,
    required this.emoji,
  });

  final String id, nameEn, nameAr, taglineEn, taglineAr, color, emoji;

  factory Brand.fromJson(Map<String, dynamic> j) => Brand(
    id: j['id'],
    nameEn: j['nameEn'],
    nameAr: j['nameAr'],
    taglineEn: j['taglineEn'],
    taglineAr: j['taglineAr'],
    color: j['color'],
    emoji: j['emoji'],
  );
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.brandId,
    required this.category,
    required this.nameEn,
    required this.nameAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.price,
    required this.emoji,
    required this.calories,
    required this.popular,
  });

  final String id, brandId, category, nameEn, nameAr, descriptionEn, descriptionAr, emoji;
  final double price;
  final int calories;
  final bool popular;

  factory MenuItem.fromJson(Map<String, dynamic> j) => MenuItem(
    id: j['id'],
    brandId: j['brandId'],
    category: j['category'],
    nameEn: j['nameEn'],
    nameAr: j['nameAr'],
    descriptionEn: j['descriptionEn'],
    descriptionAr: j['descriptionAr'],
    price: _num(j['price']),
    emoji: j['emoji'],
    calories: j['calories'],
    popular: j['popular'] ?? false,
  );
}

class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat, lng;

  factory GeoPoint.fromJson(Map<String, dynamic> j) => GeoPoint(_num(j['lat']), _num(j['lng']));

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lng == lng;
  @override
  int get hashCode => Object.hash(lat, lng);
}

/// A street name in both languages.
class StreetName {
  const StreetName(this.en, this.ar);
  final String en, ar;

  factory StreetName.fromJson(Map<String, dynamic> j) => StreetName(j['en'] as String, j['ar'] as String);
}

class Branch {
  const Branch({required this.id, required this.nameEn, required this.nameAr, required this.location});
  final String id, nameEn, nameAr;
  final GeoPoint location;

  factory Branch.fromJson(Map<String, dynamic> j) =>
      Branch(id: j['id'], nameEn: j['nameEn'], nameAr: j['nameAr'], location: GeoPoint.fromJson(j['location']));
}

class Address {
  const Address({
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.detailEn,
    required this.detailAr,
    required this.location,
  });
  final String id, labelEn, labelAr, detailEn, detailAr;
  final GeoPoint location;

  factory Address.fromJson(Map<String, dynamic> j) => Address(
    id: j['id'],
    labelEn: j['labelEn'],
    labelAr: j['labelAr'],
    detailEn: j['detailEn'],
    detailAr: j['detailAr'],
    location: GeoPoint.fromJson(j['location']),
  );
}

enum Fulfillment { pickup, delivery }

class Driver {
  const Driver({
    required this.nameEn,
    required this.nameAr,
    required this.vehicleEn,
    required this.vehicleAr,
    required this.plate,
    required this.rating,
  });
  final String nameEn, nameAr, vehicleEn, vehicleAr, plate;
  final double rating;

  factory Driver.fromJson(Map<String, dynamic> j) => Driver(
    nameEn: j['nameEn'],
    nameAr: j['nameAr'],
    vehicleEn: j['vehicleEn'],
    vehicleAr: j['vehicleAr'],
    plate: j['plate'],
    rating: _num(j['rating']),
  );
}

class DeliveryTracking {
  const DeliveryTracking({
    required this.status,
    required this.driver,
    required this.origin,
    required this.destination,
    required this.route,
    required this.position,
    required this.heading,
    required this.progress,
    required this.etaSeconds,
    this.street,
  });

  final OrderStatus status;
  final Driver driver;
  final GeoPoint origin, destination, position;
  final List<GeoPoint> route;
  final double heading, progress;
  final int etaSeconds;

  /// The street the driver is on, for routes traced from real map data.
  final StreetName? street;

  factory DeliveryTracking.fromJson(Map<String, dynamic> j) => DeliveryTracking(
    status: _status(j['status']),
    driver: Driver.fromJson(j['driver']),
    origin: GeoPoint.fromJson(j['origin']),
    destination: GeoPoint.fromJson(j['destination']),
    route: (j['route'] as List).map((e) => GeoPoint.fromJson(e)).toList(),
    position: GeoPoint.fromJson(j['position']),
    heading: _num(j['heading']),
    progress: _num(j['progress']),
    etaSeconds: (j['etaSeconds'] as num).toInt(),
    street: j['street'] == null ? null : StreetName.fromJson(j['street'] as Map<String, dynamic>),
  );
}

enum OrderStatus { placed, preparing, ready, pickedUp, outForDelivery, delivered, cancelled }

OrderStatus _status(String s) => switch (s) {
  'PLACED' => OrderStatus.placed,
  'PREPARING' => OrderStatus.preparing,
  'READY' => OrderStatus.ready,
  'PICKED_UP' => OrderStatus.pickedUp,
  'OUT_FOR_DELIVERY' => OrderStatus.outForDelivery,
  'DELIVERED' => OrderStatus.delivered,
  _ => OrderStatus.cancelled,
};

class OrderLine {
  const OrderLine({
    required this.menuItemId,
    required this.nameEn,
    required this.nameAr,
    required this.emoji,
    required this.quantity,
    required this.lineTotal,
  });

  final String menuItemId, nameEn, nameAr, emoji;
  final int quantity;
  final double lineTotal;

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
    menuItemId: j['menuItemId'],
    nameEn: j['nameEn'],
    nameAr: j['nameAr'],
    emoji: j['emoji'],
    quantity: j['quantity'],
    lineTotal: _num(j['lineTotal']),
  );
}

class Order {
  const Order({
    required this.id,
    required this.branchId,
    required this.fulfillment,
    required this.addressId,
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.deliveryFee,
    required this.total,
    required this.pointsEarned,
    required this.createdAt,
    required this.status,
  });

  final String id, branchId;
  final Fulfillment fulfillment;
  final String? addressId;
  final List<OrderLine> lines;
  final double subtotal, discount, deliveryFee, total;
  final int pointsEarned;
  final DateTime createdAt;
  final OrderStatus status;

  bool get isDelivery => fulfillment == Fulfillment.delivery;

  bool get isActive => switch (status) {
    OrderStatus.placed || OrderStatus.preparing || OrderStatus.ready || OrderStatus.outForDelivery => true,
    _ => false,
  };

  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    id: j['id'],
    branchId: j['branchId'],
    fulfillment: j['fulfillment'] == 'DELIVERY' ? Fulfillment.delivery : Fulfillment.pickup,
    addressId: j['addressId'],
    lines: (j['lines'] as List).map((e) => OrderLine.fromJson(e)).toList(),
    subtotal: _num(j['subtotal']),
    discount: _num(j['discount']),
    deliveryFee: _num(j['deliveryFee'] ?? 0),
    total: _num(j['total']),
    pointsEarned: j['pointsEarned'],
    createdAt: DateTime.parse(j['createdAt']),
    status: _status(j['status']),
  );

  Order copyWith({OrderStatus? status}) => Order(
    id: id,
    branchId: branchId,
    fulfillment: fulfillment,
    addressId: addressId,
    lines: lines,
    subtotal: subtotal,
    discount: discount,
    deliveryFee: deliveryFee,
    total: total,
    pointsEarned: pointsEarned,
    createdAt: createdAt,
    status: status ?? this.status,
  );
}

class Reward {
  const Reward({required this.id, required this.nameEn, required this.nameAr, required this.cost, required this.emoji});
  final String id, nameEn, nameAr, emoji;
  final int cost;

  factory Reward.fromJson(Map<String, dynamic> j) =>
      Reward(id: j['id'], nameEn: j['nameEn'], nameAr: j['nameAr'], cost: j['cost'], emoji: j['emoji']);
}

class LoyaltyEntry {
  const LoyaltyEntry({required this.points, required this.reasonEn, required this.reasonAr, required this.at});
  final int points;
  final String reasonEn, reasonAr;
  final DateTime at;

  factory LoyaltyEntry.fromJson(Map<String, dynamic> j) =>
      LoyaltyEntry(points: j['points'], reasonEn: j['reasonEn'], reasonAr: j['reasonAr'], at: DateTime.parse(j['at']));
}

class LoyaltyAccount {
  const LoyaltyAccount({
    required this.customerName,
    required this.points,
    required this.lifetimePoints,
    required this.tier,
    required this.nextTier,
    required this.pointsToNextTier,
    required this.tierProgress,
    required this.history,
  });

  final String customerName, tier;
  final String? nextTier;
  final int points, lifetimePoints, pointsToNextTier;
  final double tierProgress;
  final List<LoyaltyEntry> history;

  factory LoyaltyAccount.fromJson(Map<String, dynamic> j) => LoyaltyAccount(
    customerName: j['customerName'],
    points: j['points'],
    lifetimePoints: j['lifetimePoints'],
    tier: j['tier'],
    nextTier: j['nextTier'],
    pointsToNextTier: j['pointsToNextTier'],
    tierProgress: _num(j['tierProgress']),
    history: (j['history'] as List).map((e) => LoyaltyEntry.fromJson(e)).toList(),
  );
}

class CartLineRequest {
  const CartLineRequest(this.menuItemId, this.quantity);
  final String menuItemId;
  final int quantity;
  Map<String, dynamic> toJson() => {'menuItemId': menuItemId, 'quantity': quantity};
}
