import 'package:flutter/foundation.dart';

import '../../config/app_config.dart';
import '../auth/auth_session.dart';
import '../models/models.dart';
import '../services/jahez_service.dart';

enum LoadState { loading, ready, error }

/// Single source of truth for catalog, loyalty and orders. Talks to the API and
/// falls back to [demo] once if the API can't be reached at startup.
class JahezRepository extends ChangeNotifier {
  JahezRepository({required this._api, required this._demo, this.session, bool forceDemo = AppConfig.forceDemo})
    : _forceDemo = forceDemo,
      _usingDemo = forceDemo {
    session?.addListener(_onSession);
  }

  final JahezService _api;
  final JahezService _demo;
  final bool _forceDemo;
  bool _usingDemo;

  /// The signed-in user. Data is loaded for them and cleared when they sign out.
  final AuthSession? session;
  String customerId = AppConfig.customerId;
  String? _loadedFor;

  void _onSession() {
    final s = session!;
    final id = s.signedIn ? (s.offline ? AppConfig.customerId : s.user!.id) : null;
    if (id == _loadedFor) return;
    _loadedFor = id;
    _reset();
    if (id == null) return;
    customerId = id;
    _usingDemo = _forceDemo || s.offline;
    load();
  }

  void _reset() {
    state = LoadState.loading;
    loyalty = null;
    orders = const [];
    picks = null;
    inbox = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    session?.removeListener(_onSession);
    super.dispose();
  }

  JahezService get _service => _usingDemo ? _demo : _api;
  bool get isDemo => _usingDemo;

  LoadState state = LoadState.loading;
  List<Brand> brands = const [];
  List<MenuItem> menu = const [];
  List<Branch> branches = const [];
  List<Address> addresses = const [];
  List<Reward> rewards = const [];
  LoyaltyAccount? loyalty;
  List<Order> orders = const [];
  AiStatus ai = const AiStatus(enabled: false);
  Picks? picks;
  Map<String, ItemRating> ratings = const {};
  List<PromoOffer> offers = const [];
  List<InboxNote> inbox = const [];

  int get unread => inbox.where((n) => !n.read).length;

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

  Future<void> _loadFrom(JahezService s) async {
    final results = await Future.wait([
      s.brands(),
      s.menu(),
      s.branches(),
      s.rewards(),
      s.loyalty(customerId),
      s.addresses(),
    ]);
    brands = results[0] as List<Brand>;
    menu = results[1] as List<MenuItem>;
    branches = results[2] as List<Branch>;
    rewards = results[3] as List<Reward>;
    loyalty = results[4] as LoyaltyAccount;
    addresses = results[5] as List<Address>;
    orders = await s.orders(customerId);
    // AI extras never block the app from loading.
    try {
      ai = await s.aiStatus();
    } catch (_) {
      ai = const AiStatus(enabled: false);
    }
    _loadPicks(s);
    _loadExtras(s);
  }

  /// Ratings, offers and the inbox are nice to have; the menu works without them.
  Future<void> _loadExtras(JahezService s) async {
    try {
      final r = await Future.wait([s.itemRatings(), s.promoOffers(), s.inbox()]);
      ratings = r[0] as Map<String, ItemRating>;
      offers = r[1] as List<PromoOffer>;
      inbox = r[2] as List<InboxNote>;
      notifyListeners();
    } catch (e) {
      debugPrint('Ratings, offers or inbox unavailable: $e');
    }
  }

  Future<void> refreshInbox() async {
    try {
      inbox = await _service.inbox();
      notifyListeners();
    } catch (e) {
      debugPrint('Inbox unavailable: $e');
    }
  }

  Future<void> markInboxRead() async {
    if (unread == 0) return;
    inbox = [for (final n in inbox) n.markRead()];
    notifyListeners();
    try {
      await _service.markInboxRead();
    } catch (e) {
      debugPrint('Could not mark the inbox read: $e');
    }
  }

  Future<PromoQuote> checkPromo(String code, double subtotal, int redeemPoints, Fulfillment fulfillment) =>
      _service.checkPromo(code, subtotal, redeemPoints, fulfillment);

  Future<void> rate(Order order, int stars, String? comment) async {
    await _service.rate(order.id, stars, comment);
    final i = orders.indexWhere((o) => o.id == order.id);
    if (i >= 0) orders = [...orders]..[i] = orders[i].copyWith(rating: stars);
    notifyListeners();
    try {
      ratings = await _service.itemRatings();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _loadPicks(JahezService s) async {
    try {
      picks = await s.aiPicks(customerId, DateTime.now().hour);
      notifyListeners();
    } catch (e) {
      debugPrint('Picks unavailable: $e');
    }
  }

  Future<ChatReply> askAssistant(List<ChatMessage> messages, String locale) => _service.aiChat(messages, locale);

  /// After staff switch an item on or off.
  void replaceMenuItem(MenuItem item) {
    menu = [for (final m in menu) m.id == item.id ? item : m];
    notifyListeners();
  }

  Brand brand(String id) => brands.firstWhere((b) => b.id == id);
  Branch branch(String id) => branches.firstWhere((b) => b.id == id);
  MenuItem item(String id) => menu.firstWhere((m) => m.id == id);
  Address address(String id) => addresses.firstWhere((a) => a.id == id);

  Future<DeliveryTracking> fetchDelivery(String orderId) => _service.delivery(orderId);

  Future<void> refreshLoyalty() async {
    loyalty = await _service.loyalty(customerId);
    notifyListeners();
  }

  Future<void> refreshOrders() async {
    orders = await _service.orders(customerId);
    notifyListeners();
  }

  Future<Order> placeOrder(
    String branchId,
    List<CartLineRequest> lines,
    int redeemPoints, {
    Fulfillment fulfillment = Fulfillment.pickup,
    String? addressId,
    PaymentChoice payment = const PaymentChoice.cash(),
    String? promoCode,
  }) async {
    final order = await _service.placeOrder(
      customerId,
      branchId,
      lines,
      redeemPoints,
      fulfillment: fulfillment,
      addressId: addressId,
      payment: payment,
      promoCode: promoCode,
    );
    orders = [order, ...orders.where((o) => o.id != order.id)];
    if (redeemPoints > 0) loyalty = await _service.loyalty(customerId);
    notifyListeners();
    return order;
  }

  /// The customer came back from the card provider's page.
  Future<Order> confirmPayment(String id) async {
    final order = await _service.confirmPayment(id);
    _replace(order);
    return order;
  }

  Future<Order> fetchOrder(String id) async {
    final previous = orders.where((o) => o.id == id).firstOrNull;
    final order = await _service.order(id);
    _replace(order);
    // Delivered orders credit points on the server; refresh the balance once.
    if (order.status == OrderStatus.delivered && previous?.status != OrderStatus.delivered) {
      loyalty = await _service.loyalty(customerId);
      notifyListeners();
    }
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
    if (i >= 0 &&
        orders[i].status == order.status &&
        orders[i].paymentStatus == order.paymentStatus &&
        orders[i].rating == order.rating) {
      return;
    }
    final statusChanged = i < 0 || orders[i].status != order.status;
    orders = i < 0 ? [order, ...orders] : ([...orders]..[i] = order);
    notifyListeners();
    // A new status usually means a new note in the inbox.
    if (statusChanged) refreshInbox();
  }
}
