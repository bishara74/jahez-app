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
    PaymentChoice payment = const PaymentChoice.cash(),
    String? promoCode,
  });
  Future<DeliveryTracking> delivery(String orderId);
  Future<Order> order(String id);
  Future<List<Order>> orders(String customerId);
  Future<Order> pickUp(String id);
  Future<Order> cancel(String id);

  /// Asks the server whether a card payment finished on the provider's page.
  Future<Order> confirmPayment(String id);

  /// Codes the shop is advertising.
  Future<List<PromoOffer>> promoOffers();

  /// Checks [code] against a bag worth [subtotal]; throws [ApiException] with the reason when it doesn't apply.
  Future<PromoQuote> checkPromo(String code, double subtotal, int redeemPoints, Fulfillment fulfillment);

  /// Average stars per dish id.
  Future<Map<String, ItemRating>> itemRatings();

  /// Rates a finished order, once.
  Future<void> rate(String orderId, int stars, String? comment);

  /// The customer's inbox, newest first.
  Future<List<InboxNote>> inbox();
  Future<void> markInboxRead();

  /// Whether the server has an AI model configured.
  Future<AiStatus> aiStatus();

  /// Chat ordering: the reply text plus a proposed bag.
  Future<ChatReply> aiChat(List<ChatMessage> messages, String locale);

  /// Three picks for this customer at their local [hour].
  Future<Picks> aiPicks(String customerId, int hour);
}

/// Thrown when the server answered with an error the user should see.
class ApiException implements Exception {
  ApiException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}
