import 'dart:async';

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
import '../core/tatreez.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import '../order/order_tracking_screen.dart' show statusColor;

/// The branch kitchen: new orders come in, staff accept, cook and mark them ready.
/// Also the sold-out switches for the menu.
class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

enum _Col { fresh, cooking, ready, onTheWay, done }

class _StaffScreenState extends State<StaffScreen> with LiveRefresh {
  List<BoardOrder> _orders = const [];
  bool _loaded = false;
  String? _error;
  String? _branch;
  int _tab = 0;
  _Col _mobileCol = _Col.fresh;
  final Set<String> _busy = {};
  @override
  void initState() {
    super.initState();
    startLive(refresh: _refresh, wants: (e) => e.type == 'board', fast: const Duration(seconds: 3));
  }

  Future<void> _refresh() async {
    try {
      final list = await context.read<RoleApi>().board();
      if (!mounted) return;
      setState(() {
        _orders = list;
        _loaded = true;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _act(String id, Future<Order> Function(RoleApi api) action) async {
    setState(() => _busy.add(id));
    try {
      await action(context.read<RoleApi>());
      await _refresh();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, '$e'));
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  static _Col _colOf(Order o) => switch (o.status) {
    OrderStatus.placed => _Col.fresh,
    OrderStatus.preparing => _Col.cooking,
    OrderStatus.ready => _Col.ready,
    OrderStatus.outForDelivery => _Col.onTheWay,
    _ => _Col.done,
  };

  String _colLabel(AppLocalizations l, _Col c) => switch (c) {
    _Col.fresh => l.colNew,
    _Col.cooking => l.colCooking,
    _Col.ready => l.colReady,
    _Col.onTheWay => l.colOnTheWay,
    _Col.done => l.colDone,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = context.watch<AuthSession>().user!;
    final repo = context.watch<JahezRepository>();
    final visible = _orders.where((b) => _branch == null || b.order.branchId == _branch).toList();
    final byCol = {for (final c in _Col.values) c: visible.where((b) => _colOf(b.order) == c).toList()};
    final freshCount = byCol[_Col.fresh]!.length;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 1000;
            final pad = wide ? 28.0 : 16.0;
            final tabs = SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: Text(freshCount > 0 ? '${l.staffOrders} ($freshCount)' : l.staffOrders),
                ),
                ButtonSegment(value: 1, icon: const Icon(Icons.restaurant_menu, size: 18), label: Text(l.staffMenu)),
              ],
              selected: {_tab},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(pad, 14, pad, 10),
                  child: Row(
                    children: [
                      const JahezMark(size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.kitchenTitle, style: Jz.display(24)),
                            Text(
                              _branch == null
                                  ? l.allBranches
                                  : context.tr(repo.branch(_branch!).nameEn, repo.branch(_branch!).nameAr),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Jz.muted),
                            ),
                          ],
                        ),
                      ),
                      if (wide) tabs,
                      const SizedBox(width: 12),
                      UserAvatar(
                        user: user,
                        tooltip: l.account,
                        onTap: () => Navigator.of(context).push(AccountScreen.route()),
                      ),
                    ],
                  ),
                ),
                if (!wide) Padding(padding: EdgeInsets.fromLTRB(pad, 0, pad, 10), child: tabs),
                if (user.demo && _tab == 0)
                  Padding(
                    padding: EdgeInsets.fromLTRB(pad, 0, pad, 8),
                    child: _Tip(text: l.staffTip),
                  ),
                if (_tab == 1)
                  Expanded(child: _MenuSwitches(pad: pad))
                else ...[
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      children: [
                        _FilterChip(
                          label: l.allBranches,
                          selected: _branch == null,
                          onTap: () => setState(() => _branch = null),
                        ),
                        for (final b in repo.branches)
                          _FilterChip(
                            label: context.tr(b.nameEn, b.nameAr),
                            selected: _branch == b.id,
                            onTap: () => setState(() => _branch = b.id),
                          ),
                      ],
                    ),
                  ),
                  if (_error != null && !_loaded)
                    Expanded(
                      child: MessageState(
                        motif: StitchMotif.offline,
                        title: l.kitchenTitle,
                        body: _error!,
                        action: FilledButton(onPressed: _refresh, child: Text(l.retry)),
                      ),
                    )
                  else if (!_loaded)
                    const Expanded(child: Center(child: CircularProgressIndicator()))
                  else if (wide)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(pad - 6, 6, pad - 6, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final col in _Col.values)
                              Expanded(
                                child: _Column(
                                  title: _colLabel(l, col),
                                  count: byCol[col]!.length,
                                  accent: col == _Col.fresh ? Jz.pomegranate : Jz.ink,
                                  children: [for (final b in byCol[col]!) _card(b)],
                                ),
                              ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: pad, vertical: 6),
                        children: [
                          for (final col in _Col.values)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text('${_colLabel(l, col)}  ${byCol[col]!.length}'),
                                selected: _mobileCol == col,
                                onSelected: (_) => setState(() => _mobileCol = col),
                                selectedColor: Jz.ink,
                                labelStyle: TextStyle(
                                  color: _mobileCol == col ? Colors.white : Jz.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                                showCheckmark: false,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: byCol[_mobileCol]!.isEmpty
                          ? Center(
                              child: Text(l.noOrdersHere, style: const TextStyle(color: Jz.muted)),
                            )
                          : ListView(
                              padding: EdgeInsets.fromLTRB(pad, 4, pad, 24),
                              children: [for (final b in byCol[_mobileCol]!) _card(b)],
                            ),
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _card(BoardOrder b) => _OrderCard(
    key: ValueKey(b.order.id),
    board: b,
    busy: _busy.contains(b.order.id),
    onAccept: () => _act(b.order.id, (api) => api.accept(b.order.id)),
    onReady: () => _act(b.order.id, (api) => api.markReady(b.order.id)),
    onReject: () => _act(b.order.id, (api) => api.reject(b.order.id)),
  );
}

class _Column extends StatelessWidget {
  const _Column({required this.title, required this.count, required this.accent, required this.children});
  final String title;
  final int count;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Jz.ink.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(Jz.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Row(
              children: [
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: count > 0 ? accent : Jz.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(color: count > 0 ? Colors.white : Jz.muted, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: children.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(l.noOrdersHere, style: const TextStyle(color: Jz.muted)),
                  )
                : ListView(padding: const EdgeInsets.fromLTRB(8, 2, 8, 12), children: children),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    super.key,
    required this.board,
    required this.busy,
    required this.onAccept,
    required this.onReady,
    required this.onReject,
  });

  final BoardOrder board;
  final bool busy;
  final VoidCallback onAccept, onReady, onReject;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    final o = board.order;
    final text = Theme.of(context).textTheme;
    final minutes = DateTime.now().difference(o.createdAt.toLocal()).inMinutes;
    final branch = repo.branches.where((b) => b.id == o.branchId).firstOrNull;
    final address = o.addressId == null ? null : repo.addresses.where((a) => a.id == o.addressId).firstOrNull;
    final where = o.isDelivery
        ? (address == null ? l.delivery : context.tr(address.labelEn, address.labelAr))
        : (branch == null ? l.pickup : context.tr(branch.nameEn, branch.nameAr));

    Widget? footer = switch (o.status) {
      OrderStatus.placed => Row(
        children: [
          TextButton(
            onPressed: busy ? null : onReject,
            style: TextButton.styleFrom(foregroundColor: Jz.pomegranate),
            child: Text(l.reject),
          ),
          const Spacer(),
          FilledButton(
            onPressed: busy ? null : onAccept,
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: Text(l.accept),
          ),
        ],
      ),
      OrderStatus.preparing => FilledButton.icon(
        onPressed: busy ? null : onReady,
        style: FilledButton.styleFrom(backgroundColor: Jz.ink, minimumSize: const Size.fromHeight(44)),
        icon: const Icon(Icons.check, size: 18),
        label: Text(l.markReady),
      ),
      OrderStatus.ready => _Waiting(text: o.isDelivery ? l.waitingDriver : l.waitingCustomer),
      OrderStatus.outForDelivery => o.driverName == null ? null : _Waiting(text: l.drivenBy(o.driverName!)),
      _ => null,
    };

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: Jz.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Jz.radiusMd),
        side: BorderSide(color: o.status == OrderStatus.placed ? Jz.pomegranate.withValues(alpha: 0.5) : Jz.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(o.id, style: Jz.display(18)),
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: statusColor(o.status), shape: BoxShape.circle),
                ),
                const Spacer(),
                Text(
                  minutes < 1 ? l.justNow : l.minutesAgo(minutes),
                  style: text.labelMedium?.copyWith(color: Jz.muted),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(board.customerName, style: text.titleSmall),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(
                  o.isDelivery ? Icons.delivery_dining_outlined : Icons.storefront_outlined,
                  size: 16,
                  color: Jz.muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    where,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: Jz.muted),
                  ),
                ),
              ],
            ),
            const Divider(height: 18, color: Jz.line),
            for (final line in o.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text('${line.quantity}×', style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    EmojiTile(emoji: line.emoji, photoId: line.menuItemId, color: Jz.saffron, size: 26, radius: 6),
                    const SizedBox(width: 8),
                    Expanded(child: Text(context.tr(line.nameEn, line.nameAr), style: text.bodyMedium)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                _PayBadge(order: o),
                const Spacer(),
                Text(shekels(o.total), style: text.titleSmall?.copyWith(color: Jz.muted)),
              ],
            ),
            if (footer != null) ...[const SizedBox(height: 10), footer],
          ],
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Jz.saffron.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(Jz.radiusSm),
    ),
    child: Row(
      children: [
        const Icon(Icons.hourglass_top_rounded, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ],
    ),
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8, top: 6, bottom: 6),
    child: FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: Jz.pomegranate.withValues(alpha: 0.12),
      side: BorderSide(color: selected ? Jz.pomegranate : Jz.line),
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: Jz.saffron.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(Jz.radiusSm),
    ),
    child: Row(
      children: [
        const Icon(Icons.lightbulb_outline, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ],
    ),
  );
}

/// Sold-out switches, grouped by brand.
class _MenuSwitches extends StatefulWidget {
  const _MenuSwitches({required this.pad});
  final double pad;

  @override
  State<_MenuSwitches> createState() => _MenuSwitchesState();
}

class _MenuSwitchesState extends State<_MenuSwitches> {
  final Set<String> _saving = {};

  Future<void> _toggle(MenuItem item, bool available) async {
    setState(() => _saving.add(item.id));
    final repo = context.read<JahezRepository>();
    try {
      repo.replaceMenuItem(await context.read<RoleApi>().setSoldOut(item.id, !available));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(toast(context, '$e'));
    } finally {
      if (mounted) setState(() => _saving.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    return ListView(
      padding: EdgeInsets.fromLTRB(widget.pad, 4, widget.pad, 28),
      children: [
        Text(l.staffMenuHint, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Jz.muted)),
        for (final brand in repo.brands) ...[
          const SizedBox(height: 20),
          Text(context.tr(brand.nameEn, brand.nameAr), style: Jz.display(20)),
          const SizedBox(height: 8),
          Material(
            color: Jz.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Jz.radiusMd),
              side: const BorderSide(color: Jz.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: ListTile.divideTiles(
                context: context,
                color: Jz.line,
                tiles: [
                  for (final item in repo.menu.where((m) => m.brandId == brand.id))
                    SwitchListTile(
                      value: !item.soldOut,
                      onChanged: _saving.contains(item.id) ? null : (v) => _toggle(item, v),
                      secondary: EmojiTile(
                        emoji: item.emoji,
                        photoId: item.id,
                        color: Jz.saffron,
                        size: 44,
                        radius: 10,
                      ),
                      title: Text(
                        context.tr(item.nameEn, item.nameAr),
                        style: TextStyle(
                          decoration: item.soldOut ? TextDecoration.lineThrough : null,
                          color: item.soldOut ? Jz.muted : Jz.ink,
                        ),
                      ),
                      subtitle: Text(
                        item.soldOut
                            ? l.soldOut
                            : '${l.available}${context.isArabic ? '،' : ','} ${shekels(item.price)}',
                      ),
                      activeThumbColor: Colors.white,
                      activeTrackColor: Jz.ink,
                    ),
                ],
              ).toList(),
            ),
          ),
        ],
      ],
    );
  }
}

/// Paid by card, or cash still to collect: what the counter needs to know.
class _PayBadge extends StatelessWidget {
  const _PayBadge({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (label, color, icon) = switch (order.paymentStatus) {
      PaymentStatus.paid => (l.paidBadge, Jz.sage, Icons.check),
      PaymentStatus.due => (l.cashBadge(shekels(order.total)), Jz.saffron, Icons.payments_outlined),
      PaymentStatus.refunded => (l.refundedTo(order.cardLast4 ?? ''), Jz.muted, Icons.undo),
      _ => (l.paymentVoid, Jz.muted, Icons.block),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Jz.ink),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
