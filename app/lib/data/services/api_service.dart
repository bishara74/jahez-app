import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_session.dart';
import '../models/models.dart';
import 'jahez_service.dart';

class ApiService implements JahezService {
  ApiService(this.baseUrl, {this.auth, http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;

  /// Adds the signed-in user's token to requests and renews it once if the server says it expired.
  final AuthSession? auth;
  final http.Client _client;
  static const _timeout = Duration(seconds: 6);

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$baseUrl/api$path').replace(queryParameters: query);

  Future<Map<String, String>> _headers() async {
    final token = await auth?.accessToken();
    return {'Content-Type': 'application/json', 'Authorization': ?(token == null ? null : 'Bearer $token')};
  }

  /// Sends a request, and after a 401 renews the session once and tries again.
  Future<dynamic> _send(Future<http.Response> Function(Map<String, String> headers) request) async {
    var res = await request(await _headers());
    if (res.statusCode == 401 && auth != null && await auth!.recover()) {
      res = await request(await _headers());
    }
    return _decode(res);
  }

  Future<dynamic> _get(String path, [Map<String, String>? query, Duration timeout = _timeout]) =>
      _send((h) => _client.get(_uri(path, query), headers: h).timeout(timeout));

  Future<dynamic> _post(String path, [Object? body, Duration timeout = _timeout]) =>
      _send((h) => _client.post(_uri(path), headers: h, body: jsonEncode(body ?? {})).timeout(timeout));

  /// For the staff and driver tools, which only exist on the real server.
  Future<dynamic> getJson(String path, [Map<String, String>? query]) => _get(path, query);
  Future<dynamic> postJson(String path, [Object? body]) => _post(path, body);
  Future<dynamic> putJson(String path, Object body) =>
      _send((h) => _client.put(_uri(path), headers: h, body: jsonEncode(body)).timeout(_timeout));

  dynamic _decode(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final message = body is Map && body['error'] is String ? body['error'] as String : 'HTTP ${res.statusCode}';
    throw ApiException(message, res.statusCode);
  }

  List<T> _list<T>(dynamic json, T Function(Map<String, dynamic>) f) =>
      (json as List).map((e) => f(e as Map<String, dynamic>)).toList();

  @override
  Future<List<Brand>> brands() async => _list(await _get('/brands'), Brand.fromJson);

  @override
  Future<List<MenuItem>> menu() async => _list(await _get('/menu'), MenuItem.fromJson);

  @override
  Future<List<Branch>> branches() async => _list(await _get('/branches'), Branch.fromJson);

  @override
  Future<List<Address>> addresses() async => _list(await _get('/addresses'), Address.fromJson);

  @override
  Future<DeliveryTracking> delivery(String orderId) async =>
      DeliveryTracking.fromJson(await _get('/orders/$orderId/delivery'));

  @override
  Future<List<Reward>> rewards() async => _list(await _get('/rewards'), Reward.fromJson);

  @override
  Future<LoyaltyAccount> loyalty(String customerId) async => LoyaltyAccount.fromJson(await _get('/loyalty'));

  @override
  Future<LoyaltyAccount> redeem(String customerId, String rewardId) async =>
      LoyaltyAccount.fromJson(await _post('/loyalty/redeem', {'rewardId': rewardId}));

  @override
  Future<Order> placeOrder(
    String customerId,
    String branchId,
    List<CartLineRequest> lines,
    int redeemPoints, {
    Fulfillment fulfillment = Fulfillment.pickup,
    String? addressId,
    PaymentChoice payment = const PaymentChoice.cash(),
    String? promoCode,
  }) async => Order.fromJson(
    await _post('/orders', {
      'branchId': branchId,
      'fulfillment': fulfillment == Fulfillment.delivery ? 'DELIVERY' : 'PICKUP',
      'addressId': addressId,
      'items': lines.map((l) => l.toJson()).toList(),
      'redeemPoints': redeemPoints,
      'payment': payment.toJson(),
      'promoCode': ?promoCode,
    }),
  );

  @override
  Future<List<PromoOffer>> promoOffers() async => _list(await _get('/promos'), PromoOffer.fromJson);

  @override
  Future<PromoQuote> checkPromo(String code, double subtotal, int redeemPoints, Fulfillment fulfillment) async =>
      PromoQuote.fromJson(
        await _post('/promos/check', {
          'code': code,
          'subtotal': subtotal,
          'redeemPoints': redeemPoints,
          'fulfillment': fulfillment == Fulfillment.delivery ? 'DELIVERY' : 'PICKUP',
        }),
      );

  @override
  Future<Map<String, ItemRating>> itemRatings() async => {
    for (final e in (await _get('/ratings') as Map<String, dynamic>).entries)
      e.key: ItemRating.fromJson(e.value as Map<String, dynamic>),
  };

  @override
  Future<void> rate(String orderId, int stars, String? comment) =>
      _post('/orders/$orderId/rating', {'stars': stars, 'comment': ?comment});

  @override
  Future<List<InboxNote>> inbox() async => _list(await _get('/notifications'), InboxNote.fromJson);

  @override
  Future<void> markInboxRead() => _post('/notifications/read');

  @override
  Future<Order> confirmPayment(String id) async => Order.fromJson(await _post('/orders/$id/payment'));

  @override
  Future<Order> order(String id) async => Order.fromJson(await _get('/orders/$id'));

  @override
  Future<List<Order>> orders(String customerId) async => _list(await _get('/orders'), Order.fromJson);

  @override
  Future<Order> pickUp(String id) async => Order.fromJson(await _post('/orders/$id/pickup'));

  @override
  Future<Order> cancel(String id) async => Order.fromJson(await _post('/orders/$id/cancel'));

  @override
  Future<AiStatus> aiStatus() async => AiStatus.fromJson(await _get('/ai'));

  @override
  Future<ChatReply> aiChat(List<ChatMessage> messages, String locale) async => ChatReply.fromJson(
    await _post(
      '/ai/chat',
      {'locale': locale, 'messages': messages.map((m) => m.toJson()).toList()},
      // The model may call tools a few times before it answers.
      const Duration(seconds: 40),
    ),
  );

  @override
  Future<Picks> aiPicks(String customerId, int hour) async =>
      Picks.fromJson(await _get('/ai/picks', {'hour': '$hour'}, const Duration(seconds: 30)));
}
