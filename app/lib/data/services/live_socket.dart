import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../auth/auth_session.dart';

/// A nudge from the server: something changed, fetch it now.
class LiveEvent {
  const LiveEvent(this.type, this.data);
  final String type; // order, board, jobs, location
  final Map<String, dynamic> data;
  String? get orderId => data['id'] as String?;
}

/// Keeps one WebSocket open to the API while someone is signed in, and reconnects with backoff when it drops.
/// Screens listen to [events] and refresh at once; their slow polling stays as the fallback.
class LiveSocket {
  LiveSocket(this.session, String apiBaseUrl, {this.enabled = true}) : _url = _wsUrl(apiBaseUrl) {
    session.addListener(_onSession);
    _onSession();
  }

  final AuthSession session;
  final bool enabled;
  final Uri _url;
  final _events = StreamController<LiveEvent>.broadcast();
  final _state = StreamController<bool>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  int _attempt = 0;
  bool _ready = false;
  String? _userId;

  Stream<LiveEvent> get events => _events.stream;

  /// True while the socket is open and signed in.
  bool get connected => _ready;
  Stream<bool> get connectedChanges => _state.stream;

  static Uri _wsUrl(String api) {
    final u = Uri.parse(api);
    return u.replace(scheme: u.scheme == 'https' ? 'wss' : 'ws', path: '/ws');
  }

  void _onSession() {
    final id = session.signedIn && !session.offline ? session.user?.id : null;
    if (id == _userId) return;
    _userId = id;
    _close();
    if (id != null && enabled) _connect();
  }

  Future<void> _connect() async {
    _retry?.cancel();
    final forUser = _userId;
    try {
      // Throws when the server can't be reached; that must count as a drop, or we'd never try again.
      final token = await session.accessToken();
      if (token == null || forUser == null || _userId != forUser) return;
      final ch = WebSocketChannel.connect(_url);
      _channel = ch;
      await ch.ready.timeout(const Duration(seconds: 20));
      if (_channel != ch) return; // signed out, or someone else signed in, while connecting
      ch.sink.add(jsonEncode({'type': 'auth', 'token': token}));
      _sub = ch.stream.listen(_onMessage, onDone: _dropped, onError: (_) => _dropped(), cancelOnError: true);
    } catch (_) {
      if (_userId == forUser) _dropped();
    }
  }

  void _onMessage(dynamic raw) {
    final Map<String, dynamic> msg;
    try {
      msg = jsonDecode(raw as String) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final type = msg['type'] as String? ?? '';
    switch (type) {
      case 'ready':
        _attempt = 0;
        _setReady(true);
      case 'unauthorized':
        // The access token went stale between fetching and sending it; get a fresh one before retrying.
        unawaited(session.recover());
      case 'ping':
        break;
      default:
        _events.add(LiveEvent(type, msg));
    }
  }

  void _dropped() {
    _setReady(false);
    _sub?.cancel();
    _sub = null;
    _channel = null;
    if (_userId == null) return;
    // 1s, 2s, 4s ... up to 30s, with jitter so a server restart isn't hit by every app at once.
    final base = min(30, 1 << min(_attempt, 5));
    _attempt++;
    _retry?.cancel();
    _retry = Timer(Duration(milliseconds: base * 1000 + Random().nextInt(700)), _connect);
  }

  void _setReady(bool v) {
    if (_ready == v) return;
    _ready = v;
    _state.add(v);
  }

  void _close() {
    _retry?.cancel();
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
    _attempt = 0;
    _setReady(false);
  }

  void dispose() {
    session.removeListener(_onSession);
    _close();
    _events.close();
    _state.close();
  }
}
