import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_session.dart';
import '../../data/models/dashboard.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../data/services/role_api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/account_screen.dart';
import '../core/app_settings.dart';
import '../core/live_refresh.dart';
import '../core/tatreez.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import 'detail_panels.dart';
import 'figures.dart';
import 'sales_panel.dart';

/// How the branches are doing: sales, top dishes and delivery times, for a chosen period and branch.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with LiveRefresh {
  static const _periods = [7, 28, 84];

  int _days = 28;
  String? _branch;
  Dashboard? _data;
  String? _error;

  /// The chosen filters are still on their way; the old numbers stay up, dimmed.
  bool _stale = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    startLive(
      refresh: _load,
      wants: (e) => e.type == 'board',
      fast: const Duration(seconds: 15),
      slow: const Duration(minutes: 1),
    );
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final data = await context.read<RoleApi>().dashboard(_days, _branch);
      if (!mounted || request != _request) return;
      setState(() {
        _data = data;
        _error = null;
        _stale = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      // A missed background refresh is no news; numbers that don't match the filters are.
      if (_data == null || _stale) setState(() => _error = '$e');
    }
  }

  void _filter({int? days, String? branch, bool allBranches = false}) {
    setState(() {
      _days = days ?? _days;
      _branch = allBranches ? null : branch ?? _branch;
      _stale = true;
      _error = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = context.watch<AuthSession>().user!;
    final data = _data;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 860;
            final pad = wide ? 28.0 : 16.0;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(pad, 14, pad, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(header: true, child: Text(l.dashTab, style: Jz.display(26))),
                                if (data != null)
                                  Text(
                                    dateRange(context, data.from, data.to),
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Jz.muted),
                                  ),
                              ],
                            ),
                          ),
                          UserAvatar(
                            user: user,
                            tooltip: l.account,
                            onTap: () => Navigator.of(context).push(AccountScreen.route()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SegmentedButton<int>(
                            segments: [
                              for (final d in _periods) ButtonSegment(value: d, label: Text(l.dashPeriod('$d'))),
                            ],
                            selected: {_days},
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              minimumSize: WidgetStatePropertyAll(Size(48, 48)),
                              visualDensity: VisualDensity.standard,
                            ),
                            onSelectionChanged: (s) => _filter(days: s.first),
                          ),
                          _BranchMenu(
                            selected: _branch,
                            onSelected: (id) => _filter(branch: id, allBranches: id == null),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: MessageState(
                            motif: StitchMotif.offline,
                            title: l.dashTab,
                            body: _error!,
                            action: FilledButton(onPressed: _load, child: Text(l.retry)),
                          ),
                        )
                      else if (data == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 120),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        AnimatedOpacity(
                          opacity: _stale ? 0.45 : 1,
                          duration: Jz.motion(context, 160),
                          child: _Panels(
                            data: data,
                            wide: wide,
                            onBranch: (id) => _filter(branch: id),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Panels extends StatelessWidget {
  const _Panels({required this.data, required this.wide, required this.onBranch});
  final Dashboard data;
  final bool wide;
  final ValueChanged<String> onBranch;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const gap = SizedBox(width: 16, height: 16);
    final dishes = DishesPanel(dishes: data.dishes);
    final delivery = DeliveryPanel(now: data.delivery, before: data.previousDelivery);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.sample)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.science_outlined, size: 18, color: Jz.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l.dashSample, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Jz.muted)),
                ),
              ],
            ),
          ),
        SalesPanel(data: data),
        gap,
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: dishes),
              gap,
              Expanded(child: delivery),
            ],
          )
        else ...[
          dishes,
          gap,
          delivery,
        ],
        if (data.branches.length > 1) ...[gap, BranchesPanel(branches: data.branches, onOpen: onBranch)],
      ],
    );
  }
}

/// Picks one branch, or all of them.
class _BranchMenu extends StatelessWidget {
  const _BranchMenu({required this.selected, required this.onSelected});
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    final names = {null: l.allBranches, for (final b in repo.branches) b.id: context.tr(b.nameEn, b.nameAr)};
    return MenuAnchor(
      menuChildren: [
        for (final e in names.entries)
          MenuItemButton(
            onPressed: () => onSelected(e.key),
            leadingIcon: Icon(Icons.check, size: 18, color: e.key == selected ? Jz.ink : Colors.transparent),
            child: Text(e.value),
          ),
      ],
      builder: (context, menu, _) => OutlinedButton.icon(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        // As tall as the period buttons beside it, with a finger-sized area around it.
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 40)),
          tapTargetSize: MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
          textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ),
        icon: const Icon(Icons.storefront_outlined, size: 18),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(names[selected] ?? '', overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more, size: 18),
          ],
        ),
      ),
    );
  }
}
