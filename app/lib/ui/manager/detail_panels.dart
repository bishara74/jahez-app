import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/dashboard.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import 'figures.dart';

/// Chart colours checked together on white for colour-blind readers: kitchen, waiting, driving.
const _olive = Color(0xFF4F7D2A);
const _stages = [_olive, Jz.saffron, Jz.pomegranate];

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Jz.surface,
      borderRadius: BorderRadius.circular(Jz.radiusMd),
      border: Border.all(color: Jz.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: Jz.display(22))),
        ...children,
      ],
    ),
  );
}

/// A slim bar filled to [share] of its width.
class _Bar extends StatelessWidget {
  const _Bar(this.share);
  final double share;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FractionallySizedBox(
      widthFactor: share.clamp(0.0, 1.0),
      child: Container(
        height: 8,
        decoration: const BoxDecoration(
          color: _olive,
          borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(4)),
        ),
      ),
    ),
  );
}

const _figures = [FontFeature.tabularFigures()];

class DishesPanel extends StatefulWidget {
  const DishesPanel({super.key, required this.dishes});
  final List<DishSales> dishes;

  @override
  State<DishesPanel> createState() => _DishesPanelState();
}

class _DishesPanelState extends State<DishesPanel> {
  static const _short = 5;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final dishes = widget.dishes;
    return _Panel(
      title: l.dashDishes,
      children: [
        const SizedBox(height: 10),
        if (dishes.isEmpty) Text(l.dashNoSales, style: text.bodyMedium?.copyWith(color: Jz.muted)),
        for (final d in _all ? dishes : dishes.take(_short))
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  EmojiTile(emoji: d.emoji, photoId: d.menuItemId, color: Jz.saffron, size: 48, radius: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(context.tr(d.nameEn, d.nameAr), style: text.titleSmall)),
                            const SizedBox(width: 8),
                            Text(l.dashSold(count(d.quantity)), style: text.titleSmall),
                          ],
                        ),
                        const SizedBox(height: 5),
                        _Bar(d.quantity / dishes.first.quantity),
                        const SizedBox(height: 3),
                        Text(money(d.sales), style: text.bodySmall?.copyWith(color: Jz.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (dishes.length > _short)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _all = !_all),
              style: TextButton.styleFrom(
                foregroundColor: Jz.pomegranate,
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
              ),
              child: Text(_all ? l.dashFewerDishes : l.dashAllDishes(dishes.length)),
            ),
          ),
      ],
    );
  }
}

class DeliveryPanel extends StatelessWidget {
  const DeliveryPanel({super.key, required this.now, required this.before});
  final DeliveryTimes now, before;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    if (now.count == 0) {
      return _Panel(
        title: l.dashDelivery,
        children: [
          const SizedBox(height: 10),
          Text(l.dashNoDeliveries, style: text.bodyMedium?.copyWith(color: Jz.muted)),
        ],
      );
    }
    final labels = [l.dashKitchen, l.dashWaiting, l.dashDriving];
    final stages = wholeMinutes([now.kitchen, now.waiting, now.driving]);
    final saved = before.average - now.average;
    final most = now.bands.map((b) => b.count).fold(1, math.max);

    return _Panel(
      title: l.dashDelivery,
      children: [
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          children: [
            Text(duration(l, now.average), style: Jz.display(36)),
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(l.dashOrderToDoor, style: text.bodyMedium?.copyWith(color: Jz.muted)),
            ),
          ],
        ),
        // Less than half a minute either way is noise.
        if (before.count > 0 && saved.abs() >= 30)
          Text(
            saved > 0 ? l.dashFaster(duration(l, saved)) : l.dashSlower(duration(l, -saved)),
            style: text.bodyMedium,
          ),
        const SizedBox(height: 16),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Row(
              children: [
                for (final (i, s) in stages.indexed)
                  if (s > 0) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: s,
                      child: Container(height: 10, color: _stages[i]),
                    ),
                  ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final (i, s) in stages.indexed)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: _stages[i], borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(labels[i], style: text.bodyMedium)),
                  Text(duration(l, s), style: text.titleSmall),
                ],
              ),
            ),
          ),
        const Divider(height: 28, color: Jz.line),
        Text(l.dashNineInTen(duration(l, now.nineInTen)), style: text.titleSmall),
        const SizedBox(height: 8),
        for (final b in now.bands)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 118,
                    child: Text(
                      b.from == 0
                          ? l.dashUnder(b.to!)
                          : b.to == null
                          ? l.dashOver(b.from)
                          : l.dashBetween(b.from, b.to!),
                      style: text.bodySmall?.copyWith(color: Jz.muted),
                    ),
                  ),
                  Expanded(child: _Bar(b.count / most)),
                  SizedBox(
                    width: 48,
                    child: Text(
                      percent(b.count, now.count),
                      textAlign: TextAlign.end,
                      style: text.bodySmall?.copyWith(fontFeatures: _figures),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// All branches side by side; tapping one narrows the whole dashboard to it.
class BranchesPanel extends StatelessWidget {
  const BranchesPanel({super.key, required this.branches, required this.onOpen});
  final List<BranchSales> branches;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final repo = context.watch<JahezRepository>();
    final head = text.bodySmall?.copyWith(color: Jz.muted);
    final figure = text.bodyMedium?.copyWith(fontFeatures: _figures);

    Widget row(Widget name, List<String> values, TextStyle? style) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 5, child: name),
          for (final v in values)
            Expanded(
              flex: 3,
              child: Text(v, textAlign: TextAlign.end, style: style),
            ),
          const SizedBox(width: 24),
        ],
      ),
    );

    return _Panel(
      title: l.dashBranches,
      children: [
        row(Text(l.dashBranch, style: head), [l.dashSales, l.dashOrders, l.dashDeliveryShort], head),
        for (final b in branches) ...[
          const Divider(height: 1, color: Jz.line),
          InkWell(
            onTap: () => onOpen(b.branchId),
            child: Stack(
              alignment: AlignmentDirectional.centerEnd,
              children: [
                row(
                  Text(
                    context.tr(repo.branch(b.branchId).nameEn, repo.branch(b.branchId).nameAr),
                    style: text.titleSmall,
                  ),
                  [money(b.sales), count(b.orders), b.averageDelivery == 0 ? '–' : duration(l, b.averageDelivery)],
                  figure,
                ),
                const Icon(Icons.chevron_right, size: 18, color: Jz.muted),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
