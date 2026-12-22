import '../models/dashboard.dart';
import '../models/models.dart';
import 'api_service.dart';

/// An order on the staff board, with who ordered it.
class BoardOrder {
  const BoardOrder(this.order, this.customerName);
  final Order order;
  final String customerName;

  factory BoardOrder.fromJson(Map<String, dynamic> j) =>
      BoardOrder(Order.fromJson(j['order'] as Map<String, dynamic>), j['customerName'] as String? ?? 'Guest');
}

/// Branch staff, manager and driver endpoints. These need the real server and the right role.
class RoleApi {
  RoleApi(this._api);
  final ApiService _api;

  Future<List<BoardOrder>> board() async => [
    for (final j in await _api.getJson('/staff/orders') as List) BoardOrder.fromJson(j as Map<String, dynamic>),
  ];

  Future<Order> accept(String id) async => Order.fromJson(await _api.postJson('/staff/orders/$id/accept'));
  Future<Order> markReady(String id) async => Order.fromJson(await _api.postJson('/staff/orders/$id/ready'));
  Future<Order> reject(String id) async => Order.fromJson(await _api.postJson('/staff/orders/$id/reject'));

  Future<MenuItem> setSoldOut(String itemId, bool soldOut) async =>
      MenuItem.fromJson(await _api.putJson('/staff/menu/$itemId/availability', {'soldOut': soldOut}));

  /// Sales, top dishes and delivery times for the last [days], for one branch or all of them.
  Future<Dashboard> dashboard(int days, [String? branchId]) async =>
      Dashboard.fromJson(await _api.getJson('/manager/dashboard', {'days': '$days', 'branchId': ?branchId}));

  Future<List<Order>> jobs() async => [
    for (final j in await _api.getJson('/driver/jobs') as List) Order.fromJson(j as Map<String, dynamic>),
  ];

  Future<Order> takeJob(String id) async => Order.fromJson(await _api.postJson('/driver/jobs/$id/accept'));
  Future<Order> delivered(String id) async => Order.fromJson(await _api.postJson('/driver/jobs/$id/delivered'));

  Future<void> shareLocation(String id, double lat, double lng) =>
      _api.postJson('/driver/jobs/$id/location', {'lat': lat, 'lng': lng});

  Future<DeliveryTracking> tracking(String id) async =>
      DeliveryTracking.fromJson(await _api.getJson('/orders/$id/delivery'));
}
