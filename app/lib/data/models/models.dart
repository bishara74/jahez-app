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
    this.tags = const [],
    this.soldOut = false,
  });

  final String id, brandId, category, nameEn, nameAr, descriptionEn, descriptionAr, emoji;
  final double price;
  final int calories;
  final bool popular;
  final List<String> tags;

  /// Staff switched this item off for now.
  final bool soldOut;

  MenuItem withSoldOut(bool value) => MenuItem(
    id: id,
    brandId: brandId,
    category: category,
    nameEn: nameEn,
    nameAr: nameAr,
    descriptionEn: descriptionEn,
    descriptionAr: descriptionAr,
    price: price,
    emoji: emoji,
    calories: calories,
    popular: popular,
    tags: tags,
    soldOut: value,
  );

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
    tags: [for (final t in (j['tags'] as List? ?? const [])) t as String],
    soldOut: j['soldOut'] ?? false,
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
    this.update,
  });

  final OrderStatus status;
  final Driver driver;
  final GeoPoint origin, destination, position;
  final List<GeoPoint> route;
  final double heading, progress;
  final int etaSeconds;

  /// The street the driver is on, for routes traced from real map data.
  final StreetName? street;

  /// One-line live update for the customer (AI-written when the server has an AI key).
  final Bilingual? update;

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
    update: j['update'] == null ? null : Bilingual.fromJson(j['update'] as Map<String, dynamic>),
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
    this.driverName,
    this.paymentMethod = PaymentMethod.cash,
    this.paymentStatus = PaymentStatus.due,
    this.cardBrand,
    this.cardLast4,
    this.paymentUrl,
    this.promoCode,
    this.promoDiscount = 0,
    this.rating,
  });

  final String id, branchId;

  /// A promo code applied when placing, and how much it took off (food and delivery together).
  final String? promoCode;
  final double promoDiscount;

  /// The customer's stars for this order, once rated.
  final int? rating;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String? cardBrand, cardLast4;

  /// Only right after placing: the card provider's page where the customer finishes paying.
  final String? paymentUrl;

  /// Set when a driver account (not the simulated driver) took the delivery.
  final String? driverName;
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
    driverName: j['driverName'] as String?,
    paymentMethod: j['paymentMethod'] == 'CARD' ? PaymentMethod.card : PaymentMethod.cash,
    paymentStatus: PaymentStatus.parse(j['paymentStatus'] as String?),
    cardBrand: j['cardBrand'] as String?,
    cardLast4: j['cardLast4'] as String?,
    paymentUrl: j['paymentUrl'] as String?,
    promoCode: j['promoCode'] as String?,
    promoDiscount: _num(j['promoDiscount'] ?? 0),
    rating: (j['rating'] as num?)?.toInt(),
  );

  Order copyWith({OrderStatus? status, PaymentStatus? paymentStatus, int? rating}) => Order(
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
    driverName: driverName,
    paymentMethod: paymentMethod,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    cardBrand: cardBrand,
    cardLast4: cardLast4,
    promoCode: promoCode,
    promoDiscount: promoDiscount,
    rating: rating ?? this.rating,
  );
}

/// A promo code checked against the current bag.
class PromoQuote {
  const PromoQuote({
    required this.code,
    required this.discount,
    required this.descriptionEn,
    required this.descriptionAr,
    this.foodPart = 0,
  });

  final String code, descriptionEn, descriptionAr;

  /// Everything taken off, and the part of it that came off the food (points are earned on food).
  final double discount, foodPart;

  factory PromoQuote.fromJson(Map<String, dynamic> j) => PromoQuote(
    code: j['code'],
    discount: _num(j['discount']),
    foodPart: _num(j['foodPart'] ?? 0),
    descriptionEn: j['descriptionEn'] ?? '',
    descriptionAr: j['descriptionAr'] ?? '',
  );
}

/// A code the shop is advertising.
class PromoOffer {
  const PromoOffer({required this.code, required this.descriptionEn, required this.descriptionAr});

  final String code, descriptionEn, descriptionAr;

  factory PromoOffer.fromJson(Map<String, dynamic> j) =>
      PromoOffer(code: j['code'], descriptionEn: j['descriptionEn'] ?? '', descriptionAr: j['descriptionAr'] ?? '');
}

/// Average stars for a dish.
class ItemRating {
  const ItemRating(this.average, this.count);

  final double average;
  final int count;

  factory ItemRating.fromJson(Map<String, dynamic> j) => ItemRating(_num(j['average']), (j['count'] as num).toInt());
}

/// A message in the customer's inbox.
class InboxNote {
  const InboxNote({
    required this.id,
    required this.kind,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.orderId,
    required this.read,
    required this.createdAt,
  });

  final String id, kind, titleEn, titleAr, bodyEn, bodyAr;
  final String? orderId;
  final bool read;
  final DateTime createdAt;

  factory InboxNote.fromJson(Map<String, dynamic> j) => InboxNote(
    id: j['id'],
    kind: j['kind'] ?? 'order',
    titleEn: j['titleEn'] ?? '',
    titleAr: j['titleAr'] ?? '',
    bodyEn: j['bodyEn'] ?? '',
    bodyAr: j['bodyAr'] ?? '',
    orderId: j['orderId'] as String?,
    read: j['read'] == true,
    createdAt: DateTime.parse(j['createdAt']),
  );

  InboxNote markRead() => InboxNote(
    id: id,
    kind: kind,
    titleEn: titleEn,
    titleAr: titleAr,
    bodyEn: bodyEn,
    bodyAr: bodyAr,
    orderId: orderId,
    read: true,
    createdAt: createdAt,
  );
}

enum PaymentMethod { card, cash }

enum PaymentStatus {
  pending,
  paid,
  due,
  refunded,
  voided,
  failed;

  static PaymentStatus parse(String? s) => switch (s) {
    'PENDING' => pending,
    'PAID' => paid,
    'REFUNDED' => refunded,
    'VOID' => voided,
    'FAILED' => failed,
    _ => due,
  };
}

/// A card saved on this device: only the brand, last four digits and the token the card form made.
/// The full number never leaves the card form.
class SavedCard {
  const SavedCard({required this.brand, required this.last4, required this.token});
  final String brand, last4, token;

  Map<String, dynamic> toJson() => {'brand': brand, 'last4': last4, 'token': token};
  factory SavedCard.fromJson(Map<String, dynamic> j) =>
      SavedCard(brand: j['brand'] as String, last4: j['last4'] as String, token: j['token'] as String);

  String get label => '${brandLabel(brand)} •••• $last4';
}

String brandLabel(String brand) => switch (brand) {
  'visa' => 'Visa',
  'mastercard' => 'Mastercard',
  'amex' => 'Amex',
  _ => 'Card',
};

/// How the customer chose to pay at checkout.
class PaymentChoice {
  const PaymentChoice.cash() : method = PaymentMethod.cash, card = null;
  const PaymentChoice.card(SavedCard this.card) : method = PaymentMethod.card;
  final PaymentMethod method;
  final SavedCard? card;

  Map<String, dynamic> toJson() => {
    'method': method == PaymentMethod.card ? 'CARD' : 'CASH',
    if (card != null) 'cardToken': card!.token,
  };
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

/// A short text in English and Arabic.
class Bilingual {
  const Bilingual(this.en, this.ar);
  final String en, ar;

  factory Bilingual.fromJson(Map<String, dynamic> j) => Bilingual(j['en'] as String, j['ar'] as String);
}

// ---------------------------------------------------------------- AI features

class AiStatus {
  const AiStatus({required this.enabled, this.model});
  final bool enabled;
  final String? model;

  factory AiStatus.fromJson(Map<String, dynamic> j) => AiStatus(enabled: j['enabled'] == true, model: j['model']);
}

class ChatMessage {
  const ChatMessage(this.role, this.text, {this.items = const [], this.source});
  final String role; // user or assistant
  final String text;
  final List<CartLineRequest> items; // proposed bag, for assistant replies
  final String? source; // ai or rules

  bool get fromUser => role == 'user';

  Map<String, dynamic> toJson() => {'role': role, 'text': text};
}

class ChatReply {
  const ChatReply({required this.text, required this.items, required this.source});
  final String text;
  final List<CartLineRequest> items;
  final String source;

  factory ChatReply.fromJson(Map<String, dynamic> j) => ChatReply(
    text: j['text'] as String,
    items: [
      for (final i in j['items'] as List) CartLineRequest(i['menuItemId'] as String, (i['quantity'] as num).toInt()),
    ],
    source: j['source'] as String? ?? 'rules',
  );
}

class Pick {
  const Pick(this.menuItemId, this.reasonEn, this.reasonAr);
  final String menuItemId, reasonEn, reasonAr;
}

class Picks {
  const Picks({required this.titleEn, required this.titleAr, required this.items, required this.source});
  final String titleEn, titleAr, source;
  final List<Pick> items;

  factory Picks.fromJson(Map<String, dynamic> j) => Picks(
    titleEn: j['titleEn'] as String,
    titleAr: j['titleAr'] as String,
    source: j['source'] as String? ?? 'rules',
    items: [
      for (final p in j['items'] as List)
        Pick(p['menuItemId'] as String, p['reasonEn'] as String, p['reasonAr'] as String),
    ],
  );
}
