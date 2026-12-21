import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';
import 'jahez_service.dart';

class ApiService implements JahezService {
  ApiService(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  static const _timeout = Duration(seconds: 6);

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$baseUrl/api$path').replace(queryParameters: query);

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final res = await _client.get(_uri(path, query)).timeout(_timeout);
    return _decode(res);
  }

  Future<dynamic> _post(String path, [Object? body, Duration timeout = _timeout]) async {
    final res = await _client
        .post(_uri(path), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body ?? {}))
        .timeout(timeout);
    return _decode(res);
  }

  dynamic _decode(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode == 200 || res.statusCode == 201) return body;
    final message = body is Map && body['error'] is String ? body['error'] as String : 'HTTP ${res.statusCode}';
    throw ApiException(message);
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
  Future<LoyaltyAccount> loyalty(String customerId) async =>
      LoyaltyAccount.fromJson(await _get('/loyalty/$customerId'));

  @override
  Future<LoyaltyAccount> redeem(String customerId, String rewardId) async =>
      LoyaltyAccount.fromJson(await _post('/loyalty/$customerId/redeem', {'rewardId': rewardId}));

  @override
  Future<Order> placeOrder(
    String customerId,
    String branchId,
    List<CartLineRequest> lines,
    int redeemPoints, {
    Fulfillment fulfillment = Fulfillment.pickup,
    String? addressId,
  }) async => Order.fromJson(
    await _post('/orders', {
      'customerId': customerId,
      'branchId': branchId,
      'fulfillment': fulfillment == Fulfillment.delivery ? 'DELIVERY' : 'PICKUP',
      'addressId': addressId,
      'items': lines.map((l) => l.toJson()).toList(),
      'redeemPoints': redeemPoints,
    }),
  );

  @override
  Future<Order> order(String id) async => Order.fromJson(await _get('/orders/$id'));

  @override
  Future<List<Order>> orders(String customerId) async =>
      _list(await _get('/orders', {'customerId': customerId}), Order.fromJson);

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
  Future<Picks> aiPicks(String customerId, int hour) async {
    final res = await _client
        .get(_uri('/ai/picks', {'customerId': customerId, 'hour': '$hour'}))
        .timeout(const Duration(seconds: 30));
    return Picks.fromJson(_decode(res));
  }
}
