import '../models/models.dart';

/// The operations the app needs from a backend. Implemented by the real HTTP API
/// and by an in-memory demo used when the API can't be reached.
abstract interface class JahezService {
  Future<List<Brand>> brands();
  Future<List<MenuItem>> menu();
  Future<List<Branch>> branches();
  Future<List<Address>> addresses();
  Future<List<Reward>> rewards();
  Future<LoyaltyAccount> loyalty(String customerId);
  Future<LoyaltyAccount> redeem(String customerId, String rewardId);
  Future<Order> placeOrder(
    String customerId,
    String branchId,
    List<CartLineRequest> lines,
    int redeemPoints, {
    Fulfillment fulfillment = Fulfillment.pickup,
    String? addressId,
  });
  Future<DeliveryTracking> delivery(String orderId);
  Future<Order> order(String id);
  Future<List<Order>> orders(String customerId);
  Future<Order> pickUp(String id);
  Future<Order> cancel(String id);
}

/// Thrown when the server answered with an error the user should see.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}
