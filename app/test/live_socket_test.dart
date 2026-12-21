import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jahez_app/data/auth/auth_session.dart';
import 'package:jahez_app/data/services/live_socket.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs against a real local WebSocket server (no widget test binding, which would block sockets).
void main() {
  late HttpServer server;
  final hellos = StreamController<Map<String, dynamic>>.broadcast();
  final sockets = <WebSocket>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sockets.clear();
    server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((req) async {
      final ws = await WebSocketTransformer.upgrade(req);
      sockets.add(ws);
      ws.listen((raw) {
        ws.add('{"type":"ready"}');
        hellos.add(jsonDecode(raw as String) as Map<String, dynamic>);
      });
    });
  });
  tearDown(() => server.close(force: true));

  String tokens(String user, {int expiresIn = 900}) => jsonEncode({
    'accessToken': 'access-$user',
    'expiresIn': expiresIn,
    'refreshToken': 'refresh-$user',
    'user': {'id': user, 'name': user, 'role': 'CUSTOMER', 'demo': true, 'google': false, 'hasPassword': false},
  });

  test('signs in on the socket, delivers events and reconnects after a drop', () async {
    final s = AuthSession('http://test', client: MockClient((_) async => http.Response(tokens('a'), 200)));
    final live = LiveSocket(s, 'http://127.0.0.1:${server.port}');
    addTearDown(live.dispose);
    final first = hellos.stream.first;
    await s.demo();
    expect(await first, {'type': 'auth', 'token': 'access-a'});

    final event = live.events.first;
    sockets.last.add('{"type":"order","id":"J-1","status":"READY"}');
    expect((await event).orderId, 'J-1');
    expect(live.connected, isTrue);

    final again = hellos.stream.first;
    await sockets.last.close();
    expect(await again.timeout(const Duration(seconds: 5)), {'type': 'auth', 'token': 'access-a'});
  });

  test('keeps trying when the server was unreachable while renewing the token', () async {
    var down = false;
    var refreshes = 0;
    final s = AuthSession(
      'http://test',
      client: MockClient((r) async {
        if (r.url.path.endsWith('/auth/refresh') && ++refreshes == 1) throw http.ClientException('down');
        // The first token is about to expire, so connecting needs a new one.
        final body = tokens('a', expiresIn: down ? 900 : 5);
        down = true;
        return http.Response(body, 200);
      }),
    );
    final live = LiveSocket(s, 'http://127.0.0.1:${server.port}');
    addTearDown(live.dispose);
    final hello = hellos.stream.first;
    await s.demo();
    expect((await hello.timeout(const Duration(seconds: 5)))['token'], 'access-a');
    expect(refreshes, 2);
  });

  test('a new person on the device gets their own connection', () async {
    var who = 'a';
    final s = AuthSession('http://test', client: MockClient((_) async => http.Response(tokens(who), 200)));
    final live = LiveSocket(s, 'http://127.0.0.1:${server.port}');
    addTearDown(live.dispose);
    final one = hellos.stream.first;
    await s.demo();
    await one;
    await s.signOut();
    expect(live.connected, isFalse);
    who = 'b';
    final two = hellos.stream.first;
    await s.demo();
    expect((await two)['token'], 'access-b');
  });
}
