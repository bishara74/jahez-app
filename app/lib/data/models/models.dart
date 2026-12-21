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

class Branch {
  const Branch({required this.id, required this.nameEn, required this.nameAr});
  final String id, nameEn, nameAr;

  factory Branch.fromJson(Map<String, dynamic> j) => Branch(id: j['id'], nameEn: j['nameEn'], nameAr: j['nameAr']);
}

enum OrderStatus { placed, preparing, ready, pickedUp, cancelled }

OrderStatus _status(String s) => switch (s) {
  'PLACED' => OrderStatus.placed,
  'PREPARING' => OrderStatus.preparing,
  'READY' => OrderStatus.ready,
  'PICKED_UP' => OrderStatus.pickedUp,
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
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.pointsEarned,
    required this.createdAt,
    required this.status,
  });

  final String id, branchId;
  final List<OrderLine> lines;
  final double subtotal, discount, total;
  final int pointsEarned;
  final DateTime createdAt;
  final OrderStatus status;

  bool get isActive => status == OrderStatus.placed || status == OrderStatus.preparing || status == OrderStatus.ready;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    id: j['id'],
    branchId: j['branchId'],
    lines: (j['lines'] as List).map((e) => OrderLine.fromJson(e)).toList(),
    subtotal: _num(j['subtotal']),
    discount: _num(j['discount']),
    total: _num(j['total']),
    pointsEarned: j['pointsEarned'],
    createdAt: DateTime.parse(j['createdAt']),
    status: _status(j['status']),
  );

  Order copyWith({OrderStatus? status}) => Order(
    id: id,
    branchId: branchId,
    lines: lines,
    subtotal: subtotal,
    discount: discount,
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
