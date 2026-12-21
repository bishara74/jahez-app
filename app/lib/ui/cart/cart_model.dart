import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/auth/auth_session.dart';
import '../../data/models/models.dart';

class CartLine {
  CartLine(this.item, this.quantity);
  final MenuItem item;
  int quantity;
  double get total => item.price * quantity;
}

/// Client-side basket. Totals here are previews; the server recalculates on order.
class CartModel extends ChangeNotifier {
  final List<CartLine> _lines = [];
  String? branchId;
  int redeemPoints = 0;
  Fulfillment fulfillment = Fulfillment.pickup;
  String? addressId;

  /// The card saved on this device, if any (brand, last four and token only).
  SavedCard? card;

  /// Card is the default once a card is saved; otherwise cash.
  bool payByCard = false;

  static const deliveryFeeAmount = 8.0;
  static const _cardKey = 'jahez.card';

  /// The server takes at most this many of one dish per order.
  static const maxPerItem = 20;

  /// With a [session], the bag and saved card are forgotten when that person signs out,
  /// so the next one on this device doesn't inherit them.
  CartModel({this._session}) {
    _loadCard();
    _userId = _session?.user?.id;
    _session?.addListener(_onSession);
  }

  final AuthSession? _session;
  String? _userId;

  void _onSession() {
    final id = _session!.user?.id;
    if (id == _userId) return;
    final someoneLeft = _userId != null;
    _userId = id;
    if (!someoneLeft) return;
    clear();
    branchId = null;
    addressId = null;
    fulfillment = Fulfillment.pickup;
    removeCard();
  }

  @override
  void dispose() {
    _session?.removeListener(_onSession);
    super.dispose();
  }

  Future<void> _loadCard() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_cardKey);
      if (raw == null) return;
      card = SavedCard.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      payByCard = true;
      notifyListeners();
    } catch (_) {}
  }

  PaymentChoice get payment => payByCard && card != null ? PaymentChoice.card(card!) : const PaymentChoice.cash();

  void setPayByCard(bool value) {
    payByCard = value && card != null;
    notifyListeners();
  }

  Future<void> saveCard(SavedCard value) async {
    card = value;
    payByCard = true;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).setString(_cardKey, jsonEncode(value.toJson()));
    } catch (_) {}
  }

  Future<void> removeCard() async {
    card = null;
    payByCard = false;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).remove(_cardKey);
    } catch (_) {}
  }

  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;
  int get count => _lines.fold(0, (s, l) => s + l.quantity);
  double get subtotal => _lines.fold(0, (s, l) => s + l.total);
  double get discount => (redeemPoints ~/ 100).toDouble();
  double get deliveryFee => fulfillment == Fulfillment.delivery ? deliveryFeeAmount : 0;
  double get total => subtotal - discount + deliveryFee - promoDiscount;

  /// Points are earned on food only, not on the delivery fee (same rule as the server).
  int get pointsToEarn => ((subtotal - discount - (promo?.foodPart ?? 0)) * 10).floor();

  /// The code the customer typed, and its quote for the bag as it is now (null while it is being checked).
  String? promoCode;
  PromoQuote? promo;
  double get promoDiscount => promo?.discount ?? 0;

  /// What a quote depends on; when this changes the code is checked again.
  String get promoBasis => '$subtotal|$redeemPoints|${fulfillment.name}';

  void setPromo(String? code, PromoQuote? quote) {
    promoCode = code;
    promo = quote;
    notifyListeners();
  }

  void setFulfillment(Fulfillment value) {
    fulfillment = value;
    notifyListeners();
  }

  void setAddress(String id) {
    addressId = id;
    notifyListeners();
  }

  /// Largest redeemable amount: capped by balance and by the subtotal, in steps of 100.
  int maxRedeemable(int balance) {
    final bySubtotal = subtotal.floor() * 100;
    final cap = balance < bySubtotal ? balance : bySubtotal;
    return cap - cap % 100;
  }

  int quantityOf(String itemId) => _lines.where((l) => l.item.id == itemId).fold(0, (s, l) => s + l.quantity);

  void add(MenuItem item, [int quantity = 1]) {
    final existing = _lines.where((l) => l.item.id == item.id).firstOrNull;
    if (existing != null) {
      existing.quantity = min(existing.quantity + quantity, maxPerItem);
    } else {
      _lines.add(CartLine(item, min(quantity, maxPerItem)));
    }
    notifyListeners();
  }

  void setQuantity(CartLine line, int quantity) {
    if (quantity <= 0) {
      _lines.remove(line);
    } else {
      line.quantity = min(quantity, maxPerItem);
    }
    _clampRedeem();
    notifyListeners();
  }

  void setRedeem(int points) {
    redeemPoints = points;
    notifyListeners();
  }

  void setBranch(String id) {
    branchId = id;
    notifyListeners();
  }

  void _clampRedeem() {
    final max = subtotal.floor() * 100;
    if (redeemPoints > max) redeemPoints = max - max % 100;
  }

  List<CartLineRequest> toRequest() => [for (final l in _lines) CartLineRequest(l.item.id, l.quantity)];

  void clear() {
    _lines.clear();
    redeemPoints = 0;
    promoCode = null;
    promo = null;
    notifyListeners();
  }
}
