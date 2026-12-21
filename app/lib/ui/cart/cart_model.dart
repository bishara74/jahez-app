import 'package:material_ui/material_ui.dart';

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

  static const deliveryFeeAmount = 8.0;

  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;
  int get count => _lines.fold(0, (s, l) => s + l.quantity);
  double get subtotal => _lines.fold(0, (s, l) => s + l.total);
  double get discount => (redeemPoints ~/ 100).toDouble();
  double get deliveryFee => fulfillment == Fulfillment.delivery ? deliveryFeeAmount : 0;
  double get total => subtotal - discount + deliveryFee;

  /// Points are earned on food only, not on the delivery fee (same rule as the server).
  int get pointsToEarn => ((subtotal - discount) * 10).floor();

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
      existing.quantity += quantity;
    } else {
      _lines.add(CartLine(item, quantity));
    }
    notifyListeners();
  }

  void setQuantity(CartLine line, int quantity) {
    if (quantity <= 0) {
      _lines.remove(line);
    } else {
      line.quantity = quantity;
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
    notifyListeners();
  }
}
