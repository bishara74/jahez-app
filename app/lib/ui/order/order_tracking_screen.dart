import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../data/services/jahez_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tatreez.dart';
import '../core/live_refresh.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import 'delivery_map.dart';
import 'rate_order.dart';

String statusLabel(AppLocalizations l, OrderStatus s) => switch (s) {
  OrderStatus.placed => l.statusPLACED,
  OrderStatus.preparing => l.statusPREPARING,
  OrderStatus.ready => l.statusREADY,
  OrderStatus.pickedUp => l.statusPICKED_UP,
  OrderStatus.outForDelivery => l.statusOUT_FOR_DELIVERY,
  OrderStatus.delivered => l.statusDELIVERED,
  OrderStatus.cancelled => l.statusCANCELLED,
};

/// Like [statusLabel], but a delivery that is ready is waiting for its driver.
String orderStatusLabel(AppLocalizations l, Order o) =>
    o.isDelivery && o.status == OrderStatus.ready ? l.statusREADYDelivery : statusLabel(l, o.status);

String _statusHint(AppLocalizations l, Order o, String driverName) => switch (o.status) {
  OrderStatus.placed => l.hintPLACED,
  OrderStatus.preparing => o.isDelivery ? l.hintPREPARINGDelivery : l.hintPREPARING,
  OrderStatus.ready => o.isDelivery ? l.hintREADYDelivery : l.hintREADY,
  OrderStatus.pickedUp => l.hintPICKED_UP,
  OrderStatus.outForDelivery => l.hintOUT_FOR_DELIVERY(driverName),
  OrderStatus.delivered => l.hintDELIVERED,
  OrderStatus.cancelled => l.hintCANCELLED,
};

Color statusColor(OrderStatus s) => switch (s) {
  OrderStatus.placed => Jz.muted,
  OrderStatus.preparing => Jz.saffron,
  OrderStatus.ready => Jz.pomegranate,
  OrderStatus.pickedUp => Jz.ink,
  OrderStatus.outForDelivery => Jz.saffron,
  OrderStatus.delivered => Jz.ink,
  OrderStatus.cancelled => Jz.muted,
};

/// [statusColor] dark enough to read as text.
Color statusTextColor(OrderStatus s) => statusColor(s) == Jz.saffron ? Jz.saffronText : statusColor(s);

/// Live order status. Polls the API every 2 seconds while the order is active.
class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  static Route<void> route(String id) => MaterialPageRoute(builder: (_) => OrderTrackingScreen(orderId: id));

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> with LiveRefresh {
  bool _busy = false;
  int? _celebrate;
  DeliveryTracking? _tracking;
  OrderStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    // Status changes arrive over the live connection; the driver's position is still sampled
    // every second while on the road so the scooter glides along the route.
    startLive(
      refresh: _refresh,
      wants: (e) => e.orderId == widget.orderId && (e.type == 'order' || e.type == 'location'),
      fast: const Duration(seconds: 1),
      slow: const Duration(seconds: 15),
      keepFast: () => _lastStatus == OrderStatus.outForDelivery,
    );
  }

  Future<void> _refresh() async {
    final repo = context.read<JahezRepository>();
    try {
      {
        final order = await repo.fetchOrder(widget.orderId);
        final wasActive = _lastStatus != null && _lastStatus != OrderStatus.delivered;
        if (order.status == OrderStatus.delivered && wasActive && mounted) {
          setState(() => _celebrate = order.pointsEarned);
        }
        _lastStatus = order.status;
        if (order.isDelivery) {
          final tracking = await repo.fetchDelivery(order.id);
          if (mounted) setState(() => _tracking = tracking);
        }
        if (!order.isActive) stopLive();
      }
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, e.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<JahezRepository>();
    final order = repo.orders.where((o) => o.id == widget.orderId).firstOrNull;

    return Stack(
      children: [
        Scaffold(
          appBar: MediaQuery.sizeOf(context).width >= 1000 && order?.isDelivery == true
              ? pageBar(context, content: 1240, pad: 32)
              : pageBar(context, content: 640),
          body: order == null
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final details = _details(context, repo, order);
                      final map = order.isDelivery ? _deliveryPanel(context, c.maxWidth >= 1000) : null;
                      if (map != null && c.maxWidth >= 1000) {
                        // Desktop: the map leads on the left, order details on the right.
                        return ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1240),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Padding(padding: const EdgeInsets.fromLTRB(32, 0, 16, 32), child: map),
                              ),
                              Expanded(
                                flex: 2,
                                child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 32, 32), children: details),
                              ),
                            ],
                          ),
                        );
                      }
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                          children: [
                            // What is happening now, then the map, then the full story.
                            ...details.take(_leading),
                            if (map != null) ...[const SizedBox(height: 16), map],
                            ...details.skip(_leading),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
        if (_celebrate != null)
          // Covers the page for screen readers too; otherwise the map underneath takes the taps meant for Close.
          BlockSemantics(
            child: Material(
              type: MaterialType.transparency,
              child: _PointsCelebration(points: _celebrate!, onDone: () => setState(() => _celebrate = null)),
            ),
          ),
      ],
    );
  }

  Widget? _deliveryPanel(BuildContext context, bool tall) {
    final t = _tracking;
    if (t == null) {
      return Container(
        height: tall ? 560 : 320,
        decoration: BoxDecoration(color: Jz.surface, borderRadius: BorderRadius.circular(Jz.radiusLg)),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }
    return Column(
      children: [
        DeliveryMap(tracking: t, height: tall ? 560 : 320, inPage: !tall),
        const SizedBox(height: 12),
        _DriverCard(tracking: t),
      ],
    );
  }

  /// The driver's live update while a delivery is on the way (AI-written when the server has a key).
  String? _liveUpdate(BuildContext context, Order order) {
    final u = _tracking?.update;
    if (!order.isDelivery || u == null) return null;
    if (order.status != OrderStatus.outForDelivery && order.status != OrderStatus.delivered) return null;
    return context.tr(u.en, u.ar);
  }

  /// How many of [_details] come before the map on phones: number, places and the current status.
  static const _leading = 4;

  List<Widget> _details(BuildContext context, JahezRepository repo, Order order) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final branch = repo.branch(order.branchId);
    final where = order.isDelivery
        ? '${context.tr(branch.nameEn, branch.nameAr)} ${context.isArabic ? '←' : '→'} ${context.tr(repo.address(order.addressId!).labelEn, repo.address(order.addressId!).labelAr)}'
        : context.tr(branch.nameEn, branch.nameAr);
    final driverName = _tracking == null ? '' : context.tr(_tracking!.driver.nameEn, _tracking!.driver.nameAr);
    return [
      Text(l.orderNumber(order.id), style: Jz.display(36)),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(where, style: text.bodyLarge?.copyWith(color: Jz.muted)),
      ),
      const SizedBox(height: 16),
      AnimatedSwitcher(
        duration: Jz.motion(context, 300),
        child: Container(
          key: ValueKey(_liveUpdate(context, order) ?? order.status.name),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: statusColor(order.status).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(Jz.radiusMd),
          ),
          child: Text(_liveUpdate(context, order) ?? _statusHint(l, order, driverName), style: text.bodyLarge),
        ),
      ),
      const SizedBox(height: 24),
      _Timeline(status: order.status, delivery: order.isDelivery),
      const SizedBox(height: 24),
      for (final line in order.lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              EmojiTile(emoji: line.emoji, photoId: line.menuItemId, color: Jz.saffron, size: 44, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Text('${line.quantity} × ${context.tr(line.nameEn, line.nameAr)}', style: text.bodyLarge),
              ),
              Text(shekels(line.lineTotal), style: text.bodyLarge?.copyWith(color: Jz.muted)),
            ],
          ),
        ),
      if (order.discount > 0) _MoneyRow(label: l.discount, value: -order.discount),
      if (order.deliveryFee > 0) _MoneyRow(label: l.deliveryFee, value: order.deliveryFee),
      if (order.promoDiscount > 0) _MoneyRow(label: l.promoLine(order.promoCode ?? ''), value: -order.promoDiscount),
      const Divider(height: 24, color: Jz.line),
      Row(
        children: [
          Text(l.total, style: Jz.display(20)),
          const Spacer(),
          Text(shekels(order.total), style: Jz.display(20)),
        ],
      ),
      const SizedBox(height: 10),
      Builder(
        builder: (context) {
          final (icon, label) = paymentSummary(l, order);
          return Row(
            children: [
              Icon(icon, size: 18, color: Jz.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Jz.muted)),
              ),
            ],
          );
        },
      ),
      if (order.paymentStatus == PaymentStatus.pending) ...[
        const SizedBox(height: 12),
        FilledButton.tonal(
          onPressed: _busy ? null : () => _act(() => repo.confirmPayment(order.id)),
          child: Text(l.finishPayment),
        ),
      ],
      const SizedBox(height: 28),
      if (order.status == OrderStatus.delivered || order.status == OrderStatus.pickedUp) ...[
        RateOrderCard(order: order),
        const SizedBox(height: 16),
      ],
      if (order.status == OrderStatus.ready && !order.isDelivery)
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
    ];
  }
}

/// Four-step status timeline. Steps are a real sequence, so they are drawn as one.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.status, this.delivery = false});
  final OrderStatus status;
  final bool delivery;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final steps = delivery
        ? const [OrderStatus.placed, OrderStatus.preparing, OrderStatus.outForDelivery, OrderStatus.delivered]
        : const [OrderStatus.placed, OrderStatus.preparing, OrderStatus.ready, OrderStatus.pickedUp];
    final finished = status == OrderStatus.pickedUp || status == OrderStatus.delivered;
    // A packed delivery waiting for its driver still shows the kitchen step as current.
    final current = status == OrderStatus.cancelled
        ? 0
        : delivery && status == OrderStatus.ready
        ? 1
        : steps.indexOf(status);
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _TimelineStep(
            label: statusLabel(l, steps[i]),
            done: i < current || finished,
            active: i == current && status != OrderStatus.cancelled && !finished,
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
                        color: Jz.pomegranate,
                        trackColor: Jz.line,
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
                duration: Jz.motion(context, 300),
                style: (text.titleMedium ?? const TextStyle()).copyWith(
                  color: on ? Jz.ink : Jz.muted,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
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
    final animate = widget.active && Jz.motion(context, 1) != Duration.zero;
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
    final color = widget.done || widget.active ? Jz.pomegranate : Jz.line;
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
                  color: Jz.pomegranate.withValues(alpha: 0.28 * (1 - _pulse.value)),
                ),
              ),
            ),
          AnimatedContainer(
            duration: Jz.motion(context, 300),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.done ? color : Jz.surface,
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
          color: Jz.ink,
          alignment: Alignment.center,
          child: ScaleTransition(
            scale: CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 260,
                  child: TatreezBand(height: 36, color: Jz.pomegranate, accent: Jz.saffron),
                ),
                const SizedBox(height: 24),
                CountUp(
                  value: widget.points,
                  prefix: '+',
                  duration: 1600,
                  style: Jz.display(72, color: Jz.saffron),
                ),
                Text(l.points, style: Jz.display(24, color: Colors.white)),
                const SizedBox(height: 8),
                Text(l.pointsEarnedSub, style: const TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 24),
                const SizedBox(
                  width: 260,
                  child: TatreezBand(height: 36, color: Jz.pomegranate, accent: Jz.saffron),
                ),
                const SizedBox(height: 28),
                OutlinedButton(
                  onPressed: widget.onDone,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: Colors.white70),
                    minimumSize: const Size(160, 48),
                  ),
                  child: Text(l.close),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: Jz.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value < 0 ? '−${shekels(-value)}' : shekels(value), textDirection: TextDirection.ltr, style: style),
        ],
      ),
    );
  }
}

/// Who is bringing the order, and how long until it arrives.
class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.tracking});
  final DeliveryTracking tracking;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d = tracking.driver;
    final name = context.tr(d.nameEn, d.nameAr);
    // Times are compressed for the demo, so show a precise m:ss countdown.
    final secs = tracking.etaSeconds;
    final street = tracking.status == OrderStatus.outForDelivery ? tracking.street : null;
    final eta = tracking.status == OrderStatus.delivered
        ? l.etaArrived
        : '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Jz.surface,
        borderRadius: BorderRadius.circular(Jz.radiusMd),
        border: Border.all(color: Jz.line),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Jz.ink,
            child: Text(
              name.characters.first,
              style: text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.yourDriver, style: text.labelMedium?.copyWith(color: Jz.muted)),
                Row(
                  children: [
                    Flexible(
                      child: Text(name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.star_rounded, size: 16, color: Jz.saffron),
                    Text(d.rating.toStringAsFixed(1), style: text.labelLarge),
                  ],
                ),
                Text(
                  '${context.tr(d.vehicleEn, d.vehicleAr)}, ${d.plate}',
                  style: text.bodySmall?.copyWith(color: Jz.muted),
                ),
                if (street != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.near_me_rounded, size: 14, color: Jz.pomegranate),
                        const SizedBox(width: 4),
                        Flexible(
                          child: AnimatedSwitcher(
                            duration: Jz.motion(context, 250),
                            child: Text(
                              l.onStreet(context.tr(street.en, street.ar)),
                              key: ValueKey(street.en),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelMedium?.copyWith(color: Jz.ink, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (tracking.status != OrderStatus.delivered)
                Text(l.arrivingIn, style: text.labelMedium?.copyWith(color: Jz.muted)),
              Text(
                eta,
                textDirection: TextDirection.ltr,
                style: Jz.display(
                  26,
                  color: Jz.pomegranate,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One line on how the order is paid, for receipts, the kitchen board and drivers.
(IconData, String) paymentSummary(AppLocalizations l, Order o) {
  final card = o.cardLast4 == null ? l.payCard : '${brandLabel(o.cardBrand ?? '')} •••• ${o.cardLast4}';
  return switch (o.paymentStatus) {
    PaymentStatus.paid when o.paymentMethod == PaymentMethod.card => (Icons.credit_card, l.paidWith(card)),
    PaymentStatus.paid => (Icons.payments_outlined, l.paidCash),
    PaymentStatus.due => (
      Icons.payments_outlined,
      o.isDelivery ? l.cashOnDelivery(shekels(o.total)) : l.cashAtCounter(shekels(o.total)),
    ),
    PaymentStatus.refunded => (Icons.undo, l.refundedTo(card)),
    PaymentStatus.pending => (Icons.hourglass_top, l.paymentPending),
    PaymentStatus.voided || PaymentStatus.failed => (Icons.block, l.paymentVoid),
  };
}
