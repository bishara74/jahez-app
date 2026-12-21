import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jahez_app/data/auth/auth_models.dart';
import 'package:jahez_app/data/auth/auth_session.dart';
import 'package:jahez_app/data/services/api_service.dart';
import 'package:jahez_app/data/services/jahez_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

String tokens(String n, {int expiresIn = 900}) => jsonEncode({
  'accessToken': 'access-$n',
  'expiresIn': expiresIn,
  'refreshToken': 'refresh-$n',
  'user': {
    'id': 'u1',
    'email': 'sami@example.com',
    'name': 'Sami',
    'role': 'CUSTOMER',
    'demo': false,
    'google': false,
    'hasPassword': true,
  },
});

const stored = {
  'jahez.refresh': 'refresh-0',
  'jahez.user': '{"id":"u1","email":"sami@example.com","name":"Sami","role":"CUSTOMER","demo":false,"google":false,"hasPassword":true}',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<String> calls;
  setUp(() => calls = []);

  AuthSession session(Future<http.Response> Function(http.Request r) answer) => AuthSession(
    'http://test',
    client: MockClient((r) {
      if (r.url.path == '/api/auth/config') return Future.value(http.Response('{}', 200));
      calls.add('${r.method} ${r.url.path}');
      return answer(r);
    }),
  );

  test('a reload swaps the stored refresh token and stays signed in', () async {
    SharedPreferences.setMockInitialValues(stored);
    final s = session((_) async => http.Response(tokens('1'), 200));
    await s.restore();
    expect(s.signedIn, isTrue);
    expect(await s.accessToken(), 'access-1');
    expect((await SharedPreferences.getInstance()).getString('jahez.refresh'), 'refresh-1');
  });

  test('a refused refresh token signs out and forgets it', () async {
    SharedPreferences.setMockInitialValues(stored);
    final s = session((_) async => http.Response('{"error":"Please sign in again."}', 401));
    await s.restore();
    expect(s.status, AuthStatus.signedOut);
    expect((await SharedPreferences.getInstance()).getString('jahez.refresh'), isNull);
  });

  for (final status in [429, 500, 503]) {
    test('a $status while refreshing does not sign anyone out', () async {
      SharedPreferences.setMockInitialValues(stored);
      final s = session((_) async => http.Response('{"error":"busy"}', status));
      await s.restore();
      expect(s.signedIn, isTrue);
      expect(s.user?.name, 'Sami');
      expect((await SharedPreferences.getInstance()).getString('jahez.refresh'), 'refresh-0');
    });
  }

  test('requests made together share one refresh', () async {
    SharedPreferences.setMockInitialValues({});
    var n = 0;
    // Tokens that are already about to expire, so every request wants a new one.
    final s = session((_) async => http.Response(tokens('${n++}', expiresIn: n == 1 ? 10 : 900), 200));
    await s.login('sami@example.com', 'password-1');
    final got = await Future.wait([s.accessToken(), s.accessToken(), s.accessToken()]);
    expect(got.toSet(), {'access-1'});
    expect(calls.where((c) => c.endsWith('/auth/refresh')).length, 1);
  });

  test('the API client renews an expired token once and repeats the request', () async {
    SharedPreferences.setMockInitialValues({});
    var n = 0;
    final s = session((_) async => http.Response(tokens('${n++}'), 200));
    await s.login('sami@example.com', 'password-1');
    final seen = <String?>[];
    final api = ApiService(
      'http://test',
      auth: s,
      client: MockClient((r) async {
        seen.add(r.headers['Authorization']);
        return seen.length == 1 ? http.Response('{"error":"expired"}', 401) : http.Response('[]', 200);
      }),
    );
    expect(await api.brands(), isEmpty);
    expect(seen, ['Bearer access-0', 'Bearer access-1']);
  });

  test('server errors reach the caller in the server\'s words', () async {
    final api = ApiService(
      'http://test',
      client: MockClient((_) async => http.Response('{"error":"That code has ended."}', 409)),
    );
    await expectLater(
      api.brands(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'That code has ended.')
            .having((e) => e.statusCode, 'status', 409),
      ),
    );
  });

  test('the guest demo works offline when the server is unreachable, staff and driver do not', () async {
    SharedPreferences.setMockInitialValues({});
    final s = session((_) async => throw http.ClientException('down'));
    await expectLater(s.demo(role: UserRole.staff), throwsA(isA<http.ClientException>()));
    expect(s.signedIn, isFalse);
    await s.demo();
    expect(s.signedIn, isTrue);
    expect(s.offline, isTrue);
    await s.signOut();
    expect(s.offline, isFalse);
    expect(s.status, AuthStatus.signedOut);
  });

  test('a used reset link reports the error and stays open; a good one signs in', () async {
    SharedPreferences.setMockInitialValues({});
    var ok = false;
    final s = session(
      (_) async => ok ? http.Response(tokens('1'), 200) : http.Response('{"error":"This link has expired."}', 400),
    );
    s.resetToken = 'abc';
    await expectLater(s.resetPassword('abc', 'new-password'), throwsA(isA<ApiException>()));
    expect(s.resetToken, 'abc');
    ok = true;
    await s.resetPassword('abc', 'new-password');
    expect(s.resetToken, isNull);
    expect(s.signedIn, isTrue);
  });

  test('sign out tells the server and clears this device even if that fails', () async {
    SharedPreferences.setMockInitialValues({});
    final s = session((r) async {
      if (r.url.path.endsWith('/logout')) throw http.ClientException('down');
      return http.Response(tokens('1'), 200);
    });
    await s.login('sami@example.com', 'password-1');
    await s.signOut();
    expect(calls.last, 'POST /api/auth/logout');
    expect(s.user, isNull);
    expect((await SharedPreferences.getInstance()).getString('jahez.refresh'), isNull);
  });
}
