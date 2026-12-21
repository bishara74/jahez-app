import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/sumac_repository.dart';
import '../../data/services/sumac_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tatreez.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';

String statusLabel(AppLocalizations l, OrderStatus s) => switch (s) {
  OrderStatus.placed => l.statusPLACED,
  OrderStatus.preparing => l.statusPREPARING,
  OrderStatus.ready => l.statusREADY,
  OrderStatus.pickedUp => l.statusPICKED_UP,
  OrderStatus.cancelled => l.statusCANCELLED,
};

String _statusHint(AppLocalizations l, OrderStatus s) => switch (s) {
  OrderStatus.placed => l.hintPLACED,
  OrderStatus.preparing => l.hintPREPARING,
  OrderStatus.ready => l.hintREADY,
  OrderStatus.pickedUp => l.hintPICKED_UP,
  OrderStatus.cancelled => l.hintCANCELLED,
};

Color statusColor(OrderStatus s) => switch (s) {
  OrderStatus.placed => Sumac.muted,
  OrderStatus.preparing => Sumac.saffron,
  OrderStatus.ready => Sumac.sumac,
  OrderStatus.pickedUp => Sumac.ink,
  OrderStatus.cancelled => Sumac.muted,
};

/// Live order status. Polls the API every 2 seconds while the order is active.
class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  static Route<void> route(String id) => MaterialPageRoute(builder: (_) => OrderTrackingScreen(orderId: id));

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Timer? _poll;
  bool _busy = false;
  int? _celebrate;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    _refresh();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final order = await context.read<SumacRepository>().fetchOrder(widget.orderId);
      if (!order.isActive) _poll?.cancel();
    } catch (_) {
      // Keep polling; a transient network error shouldn't break the screen.
    }
  }

  Future<void> _act(Future<Order> Function() action, {bool celebrate = false}) async {
    setState(() => _busy = true);
    try {
      final order = await action();
      if (celebrate) setState(() => _celebrate = order.pointsEarned);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<SumacRepository>();
    final order = repo.orders.where((o) => o.id == widget.orderId).firstOrNull;
    final text = Theme.of(context).textTheme;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(backgroundColor: Sumac.limestone),
          body: order == null
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                      children: [
                        Text(l.orderNumber(order.id), style: Sumac.display(36)),
                        const SizedBox(height: 4),
                        Text(
                          context.tr(repo.branch(order.branchId).nameEn, repo.branch(order.branchId).nameAr),
                          style: text.bodyLarge?.copyWith(color: Sumac.muted),
                        ),
                        const SizedBox(height: 28),
                        _Timeline(status: order.status),
                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: Sumac.motion(context, 300),
                          child: Container(
                            key: ValueKey(order.status),
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: statusColor(order.status).withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(Sumac.radiusMd),
                            ),
                            child: Text(_statusHint(l, order.status), style: text.bodyLarge),
                          ),
                        ),
                        const SizedBox(height: 24),
                        for (final line in order.lines)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Text(line.emoji, style: const TextStyle(fontSize: 24)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '${line.quantity} × ${context.tr(line.nameEn, line.nameAr)}',
                                    style: text.bodyLarge,
                                  ),
                                ),
                                Text(shekels(line.lineTotal), style: text.bodyLarge?.copyWith(color: Sumac.muted)),
                              ],
                            ),
                          ),
                        const Divider(height: 24, color: Sumac.line),
                        Row(
                          children: [
                            Text(l.total, style: Sumac.display(20)),
                            const Spacer(),
                            Text(shekels(order.total), style: Sumac.display(20)),
                          ],
                        ),
                        const SizedBox(height: 28),
                        if (order.status == OrderStatus.ready)
                          FilledButton.icon(
                            onPressed: _busy ? null : () => _act(() => repo.pickUp(order.id), celebrate: true),
                            icon: const Icon(Icons.check),
                            label: Text(l.confirmPickup),
                          ),
                        if (order.status == OrderStatus.placed)
                          OutlinedButton(
                            onPressed: _busy ? null : () => _act(() => repo.cancel(order.id)),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                            child: Text(l.cancelOrder),
                          ),
                      ],
                    ),
                  ),
                ),
        ),
        if (_celebrate != null)
          Material(
            type: MaterialType.transparency,
            child: _PointsCelebration(points: _celebrate!, onDone: () => setState(() => _celebrate = null)),
          ),
      ],
    );
  }
}

/// Four-step status timeline. Steps are a real sequence, so they are drawn as one.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const steps = [OrderStatus.placed, OrderStatus.preparing, OrderStatus.ready, OrderStatus.pickedUp];
    final current = status == OrderStatus.cancelled ? 0 : steps.indexOf(status);
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _TimelineStep(
            label: statusLabel(l, steps[i]),
            done: i < current || status == OrderStatus.pickedUp,
            active: i == current && status != OrderStatus.cancelled && status != OrderStatus.pickedUp,
            last: i == steps.length - 1,
            lineProgress: i < current ? 1 : 0,
          ),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.label,
    required this.done,
    required this.active,
    required this.last,
    required this.lineProgress,
  });

  final String label;
  final bool done, active, last;
  final double lineProgress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final on = done || active;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                _Marker(done: done, active: active),
                if (!last)
                  Expanded(
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: StitchProgress(
                        progress: lineProgress,
                        size: 12,
                        color: Sumac.sumac,
                        trackColor: Sumac.line,
                        duration: const Duration(milliseconds: 700),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 6, bottom: last ? 0 : 36),
              child: AnimatedDefaultTextStyle(
                duration: Sumac.motion(context, 300),
                style: (text.titleMedium ?? const TextStyle()).copyWith(
                  color: on ? Sumac.ink : Sumac.muted.withValues(alpha: 0.6),
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(label),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Marker extends StatefulWidget {
  const _Marker({required this.done, required this.active});
  final bool done, active;

  @override
  State<_Marker> createState() => _MarkerState();
}

class _MarkerState extends State<_Marker> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Marker old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate = widget.active && Sumac.motion(context, 1) != Duration.zero;
    if (animate && !_pulse.isAnimating) _pulse.repeat();
    if (!animate) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.done || widget.active ? Sumac.sumac : Sumac.line;
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => Container(
                width: 20 + 16 * _pulse.value,
                height: 20 + 16 * _pulse.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Sumac.sumac.withValues(alpha: 0.28 * (1 - _pulse.value)),
                ),
              ),
            ),
          AnimatedContainer(
            duration: Sumac.motion(context, 300),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.done ? color : Sumac.surface,
              border: Border.all(color: color, width: 3),
            ),
            child: widget.done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
          ),
        ],
      ),
    );
  }
}

/// Full-screen moment when points are credited after pickup.
class _PointsCelebration extends StatefulWidget {
  const _PointsCelebration({required this.points, required this.onDone});
  final int points;
  final VoidCallback onDone;

  @override
  State<_PointsCelebration> createState() => _PointsCelebrationState();
}

class _PointsCelebrationState extends State<_PointsCelebration> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: widget.onDone,
      child: FadeTransition(
        opacity: _c,
        child: Container(
          color: Sumac.ink.withValues(alpha: 0.92),
          alignment: Alignment.center,
          child: ScaleTransition(
            scale: CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 260,
                  child: TatreezBand(height: 36, color: Sumac.sumac, accent: Sumac.saffron),
                ),
                const SizedBox(height: 24),
                CountUp(
                  value: widget.points,
                  prefix: '+',
                  duration: 1600,
                  style: Sumac.display(72, color: Sumac.saffron),
                ),
                Text(l.points, style: Sumac.display(24, color: Colors.white)),
                const SizedBox(height: 8),
                Text(l.pointsEarnedSub, style: const TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 24),
                const SizedBox(
                  width: 260,
                  child: TatreezBand(height: 36, color: Sumac.sumac, accent: Sumac.saffron),
                ),
                const SizedBox(height: 28),
                OutlinedButton(
                  onPressed: widget.onDone,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    minimumSize: const Size(160, 48),
                  ),
                  child: Text(MaterialLocalizations.of(context).closeButtonLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
