import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../data/services/role_api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/account_screen.dart';
import '../core/app_settings.dart';
import '../core/jahez_mark.dart';
import '../core/live_refresh.dart';
import '../core/tokens.dart';
import '../order/delivery_map.dart';
import '../order/order_tracking_screen.dart' show paymentSummary;
import '../core/widgets.dart';

/// The driver's app: take a ready delivery, drive it (optionally sharing real GPS), hand it over.
class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> with LiveRefresh {
  List<Order> _jobs = const [];
  DeliveryTracking? _tracking;
  bool _loaded = false;
  bool _busy = false;
  bool _sharing = false;
  String? _locationNote;
  StreamSubscription<Position>? _gps;
  DateTime _lastSent = DateTime.fromMillisecondsSinceEpoch(0);

  Order? get _active => _jobs.where((o) => o.status == OrderStatus.outForDelivery).firstOrNull;

  @override
  void initState() {
    super.initState();
    startLive(refresh: _refresh, wants: (e) => e.type == 'jobs');
  }

  @override
  void dispose() {
    _gps?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final api = context.read<RoleApi>();
    try {
      final jobs = await api.jobs();
      final active = jobs.where((o) => o.status == OrderStatus.outForDelivery).firstOrNull;
      final tracking = active == null ? null : await api.tracking(active.id);
      if (!mounted) return;
      if (active == null && _sharing) _stopSharing();
      setState(() {
        _jobs = jobs;
        _tracking = tracking;
        _loaded = true;
      });
    } catch (_) {}
  }

  Future<void> _run(Future<void> Function(RoleApi api) action, {String? done}) async {
    setState(() => _busy = true);
    try {
      await action(context.read<RoleApi>());
      await _refresh();
      if (done != null && mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, done));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, '$e'));
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSharing(bool on, String orderId) async {
    final l = AppLocalizations.of(context);
    if (!on) {
      _stopSharing();
      return;
    }
    final api = context.read<RoleApi>();
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        setState(() => _locationNote = l.locationDenied);
        return;
      }
      _gps =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
          ).listen((p) {
            // At most one update every 3 seconds is plenty for a moving scooter.
            if (DateTime.now().difference(_lastSent) < const Duration(seconds: 3)) return;
            _lastSent = DateTime.now();
            api.shareLocation(orderId, p.latitude, p.longitude).catchError((_) {});
          }, onError: (_) => mounted ? setState(() => _locationNote = l.locationDenied) : null);
      setState(() {
        _sharing = true;
        _locationNote = null;
      });
    } catch (_) {
      setState(() => _locationNote = l.locationDenied);
    }
  }

  void _stopSharing() {
    _gps?.cancel();
    _gps = null;
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = context.watch<AuthSession>().user!;
    final active = _active;
    final waiting = _jobs.where((o) => o.status == OrderStatus.ready).toList();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Row(
                  children: [
                    const JahezMark(size: 40),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l.driverJobs, style: Jz.display(24))),
                    UserAvatar(
                      user: user,
                      tooltip: l.account,
                      onTap: () => Navigator.of(context).push(AccountScreen.route()),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (user.demo && active == null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Jz.saffron.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(Jz.radiusSm),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lightbulb_outline, size: 18),
                        const SizedBox(width: 10),
                        Expanded(child: Text(l.driverTip, style: Theme.of(context).textTheme.bodySmall)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (!_loaded)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (active != null)
                  _ActiveJob(
                    order: active,
                    tracking: _tracking,
                    busy: _busy,
                    sharing: _sharing,
                    locationNote: _locationNote,
                    onShare: (v) => _toggleSharing(v, active.id),
                    onDelivered: () => _run((api) => api.delivered(active.id), done: l.deliveredThanks),
                  )
                else ...[
                  Text(l.availableJobs, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  if (waiting.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Jz.surface,
                        borderRadius: BorderRadius.circular(Jz.radiusMd),
                        border: Border.all(color: Jz.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.delivery_dining_outlined, size: 32, color: Jz.muted),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(l.noJobs, style: const TextStyle(color: Jz.muted)),
                          ),
                        ],
                      ),
                    ),
                  for (final o in waiting)
                    _JobCard(order: o, busy: _busy, onTake: () => _run((api) => api.takeJob(o.id))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.order, required this.busy, required this.onTake});
  final Order order;
  final bool busy;
  final VoidCallback onTake;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    final branch = repo.branches.where((b) => b.id == order.branchId).firstOrNull;
    final address = repo.addresses.where((a) => a.id == order.addressId).firstOrNull;
    final text = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Jz.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Jz.radiusMd),
        side: const BorderSide(color: Jz.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(order.id, style: Jz.display(20)),
                const Spacer(),
                Text(l.itemsCount(order.itemCount), style: text.labelLarge?.copyWith(color: Jz.muted)),
              ],
            ),
            const SizedBox(height: 10),
            _Leg(icon: Icons.storefront_outlined, text: branch == null ? '' : context.tr(branch.nameEn, branch.nameAr)),
            _Leg(
              icon: Icons.location_on_outlined,
              text: address == null ? '' : context.tr(address.labelEn, address.labelAr),
              strong: true,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy ? null : onTake,
              icon: const Icon(Icons.delivery_dining),
              label: Text(l.takeJob),
            ),
          ],
        ),
      ),
    );
  }
}

class _Leg extends StatelessWidget {
  const _Leg({required this.icon, required this.text, this.strong = false});
  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Icon(icon, size: 18, color: strong ? Jz.pomegranate : Jz.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(fontWeight: strong ? FontWeight.w600 : FontWeight.w400, color: strong ? Jz.ink : Jz.muted),
          ),
        ),
      ],
    ),
  );
}

class _ActiveJob extends StatelessWidget {
  const _ActiveJob({
    required this.order,
    required this.tracking,
    required this.busy,
    required this.sharing,
    required this.locationNote,
    required this.onShare,
    required this.onDelivered,
  });

  final Order order;
  final DeliveryTracking? tracking;
  final bool busy, sharing;
  final String? locationNote;
  final ValueChanged<bool> onShare;
  final VoidCallback onDelivered;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    final address = repo.addresses.where((a) => a.id == order.addressId).firstOrNull;
    final text = Theme.of(context).textTheme;
    final street = tracking?.street;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.yourDelivery, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(l.driveTo(address == null ? '' : context.tr(address.labelEn, address.labelAr)), style: Jz.display(26)),
        if (street != null)
          Text(l.onStreet(context.tr(street.en, street.ar)), style: text.bodyLarge?.copyWith(color: Jz.muted)),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(Jz.radiusMd),
          child: tracking == null
              ? const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()))
              : DeliveryMap(tracking: tracking!, height: 300),
        ),
        const SizedBox(height: 14),
        Material(
          color: Jz.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Jz.radiusMd),
            side: const BorderSide(color: Jz.line),
          ),
          child: Column(
            children: [
              SwitchListTile(
                value: sharing,
                onChanged: onShare,
                secondary: Icon(sharing ? Icons.my_location : Icons.location_searching),
                title: Text(l.shareLocation),
                subtitle: Text(locationNote ?? (sharing ? l.sharingLocation : l.locationDenied)),
                activeThumbColor: Colors.white,
                activeTrackColor: Jz.ink,
              ),
              const Divider(height: 1, color: Jz.line),
              for (final line in order.lines)
                ListTile(
                  dense: true,
                  leading: EmojiTile(
                    emoji: line.emoji,
                    photoId: line.menuItemId,
                    color: Jz.saffron,
                    size: 36,
                    radius: 9,
                  ),
                  title: Text('${line.quantity}× ${context.tr(line.nameEn, line.nameAr)}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: (order.paymentStatus == PaymentStatus.due ? Jz.saffron : Jz.sage).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(Jz.radiusSm),
          ),
          child: Row(
            children: [
              Icon(order.paymentStatus == PaymentStatus.due ? Icons.payments_outlined : Icons.check_circle, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  order.paymentStatus == PaymentStatus.due
                      ? l.collectCash(shekels(order.total))
                      : paymentSummary(l, order).$2,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : onDelivered,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(l.markDelivered),
        ),
      ],
    );
  }
}
