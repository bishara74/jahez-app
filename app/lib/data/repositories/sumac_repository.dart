import 'package:flutter/foundation.dart';

import '../../config/app_config.dart';
import '../models/models.dart';
import '../services/sumac_service.dart';

enum LoadState { loading, ready, error }

/// Single source of truth for catalog, loyalty and orders. Talks to the API and
/// falls back to [demo] once if the API can't be reached at startup.
class SumacRepository extends ChangeNotifier {
  SumacRepository({required this._api, required this._demo, bool forceDemo = AppConfig.forceDemo})
    : _usingDemo = forceDemo;

  final SumacService _api;
  final SumacService _demo;
  bool _usingDemo;

  SumacService get _service => _usingDemo ? _demo : _api;
  bool get isDemo => _usingDemo;

  LoadState state = LoadState.loading;
  List<Brand> brands = const [];
  List<MenuItem> menu = const [];
  List<Branch> branches = const [];
  List<Reward> rewards = const [];
  LoyaltyAccount? loyalty;
  List<Order> orders = const [];

  static const customerId = AppConfig.customerId;

  Future<void> load() async {
    state = LoadState.loading;
    notifyListeners();
    try {
      await _loadFrom(_service);
    } catch (e) {
      if (_usingDemo) {
        state = LoadState.error;
        notifyListeners();
        return;
      }
      debugPrint('API unreachable ($e); switching to demo data.');
      _usingDemo = true;
      try {
        await _loadFrom(_demo);
      } catch (_) {
        state = LoadState.error;
        notifyListeners();
        return;
      }
    }
    state = LoadState.ready;
    notifyListeners();
  }

  Future<void> _loadFrom(SumacService s) async {
    final results = await Future.wait([s.brands(), s.menu(), s.branches(), s.rewards(), s.loyalty(customerId)]);
    brands = results[0] as List<Brand>;
    menu = results[1] as List<MenuItem>;
    branches = results[2] as List<Branch>;
    rewards = results[3] as List<Reward>;
    loyalty = results[4] as LoyaltyAccount;
    orders = await s.orders(customerId);
  }

  Brand brand(String id) => brands.firstWhere((b) => b.id == id);
  Branch branch(String id) => branches.firstWhere((b) => b.id == id);
  MenuItem item(String id) => menu.firstWhere((m) => m.id == id);

  Future<void> refreshLoyalty() async {
    loyalty = await _service.loyalty(customerId);
    notifyListeners();
  }

  Future<void> refreshOrders() async {
    orders = await _service.orders(customerId);
    notifyListeners();
  }

  Future<Order> placeOrder(String branchId, List<CartLineRequest> lines, int redeemPoints) async {
    final order = await _service.placeOrder(customerId, branchId, lines, redeemPoints);
    orders = [order, ...orders.where((o) => o.id != order.id)];
    if (redeemPoints > 0) loyalty = await _service.loyalty(customerId);
    notifyListeners();
    return order;
  }

  Future<Order> fetchOrder(String id) async {
    final order = await _service.order(id);
    _replace(order);
    return order;
  }

  Future<Order> pickUp(String id) async {
    final order = await _service.pickUp(id);
    _replace(order);
    loyalty = await _service.loyalty(customerId);
    notifyListeners();
    return order;
  }

  Future<Order> cancel(String id) async {
    final order = await _service.cancel(id);
    _replace(order);
    loyalty = await _service.loyalty(customerId);
    notifyListeners();
    return order;
  }

  Future<void> redeem(Reward reward) async {
    loyalty = await _service.redeem(customerId, reward.id);
    notifyListeners();
  }

  void _replace(Order order) {
    final i = orders.indexWhere((o) => o.id == order.id);
    if (i >= 0 && orders[i].status == order.status) return;
    orders = i < 0 ? [order, ...orders] : ([...orders]..[i] = order);
    notifyListeners();
  }
}
