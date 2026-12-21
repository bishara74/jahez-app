import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/page_url.dart';
import '../services/jahez_service.dart';
import 'auth_models.dart';

enum AuthStatus { starting, signedOut, signedIn }

/// Holds the signed-in user and their tokens.
///
/// The access token lives only in memory (15 minutes). The refresh token is kept
/// in local storage so a reload keeps you signed in; the server rotates it on every
/// use and ends the whole session if an old one is replayed.
class AuthSession extends ChangeNotifier {
  AuthSession(this.baseUrl, {http.Client? client, this.offline = false}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  /// No server at all (DEMO_MODE builds, or the server stayed unreachable): a local demo user.
  bool offline;

  static const _refreshKey = 'jahez.refresh';
  static const _userKey = 'jahez.user';
  static const _timeout = Duration(seconds: 12);

  /// Free hosting sleeps; the first request after a quiet spell can take most of a minute.
  static const _wakeTimeout = Duration(seconds: 75);

  AuthStatus status = AuthStatus.starting;
  AppUser? user;
  AuthConfig config = const AuthConfig();
  String? _access;
  DateTime? _accessExpires;
  String? _refresh;
  Future<bool>? _refreshing;

  /// Set when the link in a password reset email opened the app.
  String? resetToken;

  /// Asks the welcome screen to open on the sign-up form (after leaving a demo account).
  bool openSignUp = false;

  bool get signedIn => status == AuthStatus.signedIn;

  Uri _uri(String path) => Uri.parse('$baseUrl/api$path');

  Future<Map<String, dynamic>?> _post(String path, Object? body, {Duration? timeout, String? bearer}) async {
    final res = await _client
        .post(
          _uri(path),
          headers: {'Content-Type': 'application/json', 'Authorization': ?(bearer == null ? null : 'Bearer $bearer')},
          body: jsonEncode(body ?? {}),
        )
        .timeout(timeout ?? _timeout);
    final decoded = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return decoded is Map<String, dynamic> ? decoded : null;
    throw ApiException(
      decoded is Map && decoded['error'] is String ? decoded['error'] as String : 'HTTP ${res.statusCode}',
      res.statusCode,
    );
  }

  /// Reads the stored session and the server's sign-in options.
  Future<void> restore() async {
    final link = Uri.base.queryParameters['reset'];
    if (link != null && link.isNotEmpty) resetToken = link;
    if (offline) {
      _setOfflineUser();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _refresh = prefs.getString(_refreshKey);
    final cached = prefs.getString(_userKey);
    unawaited(loadConfig());
    if (_refresh == null) {
      _set(AuthStatus.signedOut);
      return;
    }
    if (cached != null) user = AppUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
    try {
      final ok = await refresh(timeout: _wakeTimeout);
      if (!ok) _set(AuthStatus.signedOut);
    } catch (e) {
      // Server unreachable: keep the stored session and let the app fall back to demo data.
      debugPrint('Session restore failed: $e');
      _set(user == null ? AuthStatus.signedOut : AuthStatus.signedIn);
    }
  }

  Future<void> loadConfig() async {
    try {
      final res = await _client.get(_uri('/auth/config')).timeout(_wakeTimeout);
      if (res.statusCode == 200) {
        config = AuthConfig.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// A valid access token, refreshed first if it is about to expire.
  Future<String?> accessToken() async {
    if (offline) return null;
    final expires = _accessExpires;
    if (_access != null && expires != null && DateTime.now().isBefore(expires.subtract(const Duration(seconds: 30)))) {
      return _access;
    }
    if (_refresh == null) return null;
    await refresh();
    return _access;
  }

  /// Swaps the refresh token for new tokens. Concurrent callers share one request,
  /// since a second use of the same refresh token would end the session.
  Future<bool> refresh({Duration? timeout}) {
    return _refreshing ??= _doRefresh(timeout).whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRefresh(Duration? timeout) async {
    final token = _refresh;
    if (token == null) return false;
    try {
      final json = await _post('/auth/refresh', {'refreshToken': token}, timeout: timeout);
      await _accept(AuthTokens.fromJson(json!));
      return true;
    } on ApiException catch (e) {
      // Only a refusal ends the session. A busy or broken server (429, 5xx) says nothing about the token.
      if (e.statusCode != 400 && e.statusCode != 401 && e.statusCode != 403) rethrow;
      await _clear();
      return false;
    }
  }

  Future<void> _accept(AuthTokens t) async {
    _access = t.accessToken;
    _accessExpires = DateTime.now().add(Duration(seconds: t.expiresIn));
    _refresh = t.refreshToken;
    user = t.user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_refreshKey, t.refreshToken);
    await prefs.setString(_userKey, jsonEncode(t.user.toJson()));
    offline = false;
    _set(AuthStatus.signedIn);
  }

  Future<void> _clear() async {
    _access = null;
    _accessExpires = null;
    _refresh = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_refreshKey);
    await prefs.remove(_userKey);
    _set(AuthStatus.signedOut);
  }

  void _set(AuthStatus s) {
    status = s;
    notifyListeners();
  }

  void _setOfflineUser() {
    offline = true;
    user = const AppUser(
      id: 'demo',
      name: 'Layla',
      role: UserRole.customer,
      demo: true,
      google: false,
      hasPassword: false,
    );
    _set(AuthStatus.signedIn);
  }

  Future<void> register(String name, String email, String password) async => _accept(
    AuthTokens.fromJson((await _post('/auth/register', {'name': name, 'email': email, 'password': password}))!),
  );

  Future<void> login(String email, String password) async =>
      _accept(AuthTokens.fromJson((await _post('/auth/login', {'email': email, 'password': password}))!));

  Future<void> google(String idToken) async =>
      _accept(AuthTokens.fromJson((await _post('/auth/google', {'idToken': idToken}))!));

  /// One tap demo account. Falls back to an offline demo if the server can't be reached.
  Future<void> demo({UserRole role = UserRole.customer}) async {
    try {
      final json = await _post('/auth/demo', {'role': role.wire}, timeout: _wakeTimeout);
      await _accept(AuthTokens.fromJson(json!));
    } on ApiException {
      rethrow;
    } catch (e) {
      debugPrint('Server unreachable ($e); starting an offline demo.');
      if (role != UserRole.customer) rethrow;
      _setOfflineUser();
    }
  }

  Future<void> forgotPassword(String email) => _post('/auth/forgot', {'email': email});

  Future<void> resetPassword(String token, String password) async {
    final json = await _post('/auth/reset', {'token': token, 'password': password});
    resetToken = null;
    clearPageQuery();
    await _accept(AuthTokens.fromJson(json!));
  }

  void dismissReset() {
    resetToken = null;
    clearPageQuery();
    notifyListeners();
  }

  Future<void> rename(String name) async {
    final res = await _client
        .patch(
          _uri('/me'),
          headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer ${await accessToken()}'},
          body: jsonEncode({'name': name}),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw ApiException('HTTP ${res.statusCode}');
    await _updateUser(AppUser.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>));
  }

  /// Changing the password ends every session, so this device signs straight back in with it.
  Future<void> changePassword(String? current, String next) async {
    final json = await _post('/me/password', {
      'currentPassword': current,
      'newPassword': next,
    }, bearer: await accessToken());
    final updated = AppUser.fromJson(json!);
    if (updated.email != null) {
      await login(updated.email!, next);
    } else {
      await _clear();
    }
  }

  Future<void> _updateUser(AppUser u) async {
    user = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(u.toJson()));
    notifyListeners();
  }

  Future<void> signOut() async {
    final token = _refresh;
    if (token != null && !offline) {
      try {
        await _post('/auth/logout', {'refreshToken': token});
      } catch (_) {}
    }
    offline = false;
    await _clear();
  }

  Future<void> signOutEverywhere() async {
    await _post('/auth/logout-all', null, bearer: await accessToken());
    await _clear();
  }

  /// Called by the API client when the server rejects our token.
  Future<bool> recover() async {
    if (_refresh == null) return false;
    _access = null;
    final ok = await refresh();
    return ok;
  }
}
