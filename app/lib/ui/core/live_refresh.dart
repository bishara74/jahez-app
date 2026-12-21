import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/services/live_socket.dart';

/// Refreshes a screen when the server says something changed, and polls slowly as a safety net.
/// Without a live connection it falls back to polling every [fast] tick.
mixin LiveRefresh<T extends StatefulWidget> on State<T> {
  StreamSubscription<LiveEvent>? _liveSub;
  Timer? _tick;
  LiveSocket? _live;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  bool _running = false;

  bool get liveConnected => _live?.connected ?? false;

  void startLive({
    required Future<void> Function() refresh,
    required bool Function(LiveEvent e) wants,
    Duration fast = const Duration(seconds: 2),
    Duration slow = const Duration(seconds: 20),
    bool Function()? keepFast,
  }) {
    try {
      _live = context.read<LiveSocket>();
    } on ProviderNotFoundException {
      _live = null;
    }
    Future<void> run() async {
      if (_running || !mounted) return;
      _running = true;
      _last = DateTime.now();
      try {
        await refresh();
      } finally {
        _running = false;
      }
    }

    _liveSub = _live?.events.where(wants).listen((_) => run());
    _tick = Timer.periodic(fast, (_) {
      final due = DateTime.now().difference(_last) >= slow;
      if (!liveConnected || due || (keepFast?.call() ?? false)) run();
    });
    run();
  }

  void stopLive() {
    _tick?.cancel();
    _tick = null;
    _liveSub?.cancel();
    _liveSub = null;
  }

  @override
  void dispose() {
    stopLive();
    super.dispose();
  }
}
