import 'package:material_ui/material_ui.dart';

import '../../data/models/dashboard.dart';
import '../../l10n/app_localizations.dart';
import '../core/tokens.dart';
import 'figures.dart';
import 'stitch_chart.dart';

/// The headline: what came in, how it compares, and the days sewn as columns on dark cloth.
class SalesPanel extends StatefulWidget {
  const SalesPanel({super.key, required this.data});
  final Dashboard data;

  @override
  State<SalesPanel> createState() => _SalesPanelState();
}

class _SalesPanelState extends State<SalesPanel> {
  int? _pointed;
  bool _table = false;

  static const _soft = Color(0xFFC9D3C6);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d = widget.data;
    final weekly = d.days > 28;
    final points = weekly ? SalesDay.weeks(d.daily) : d.daily;
    var best = 0;
    for (var i = 0; i < points.length; i++) {
      if (points[i].sales > points[best].sales) best = i;
    }
    final shown = _pointed ?? best;
    final p = points[shown];

    String when(SalesDay p) =>
        weekly ? dateRange(context, p.date, p.date.add(const Duration(days: 6))) : dayAndDate(context, p.date);
    final bestText = weekly ? l.dashBestWeek(when(points[best])) : l.dashBestDay(when(points[best]));
    final readout = _pointed == null
        ? bestText
        : shown == points.length - 1
        ? l.dashSoFar(when(p))
        : when(p);
    final reading = salesAndOrders(context, l, p.sales, p.orders);

    final figures = [
      (l.dashOrders, count(d.totals.orders), change(d.totals.orders.toDouble(), d.previous.orders.toDouble())),
      (l.dashAverageOrder, money(d.totals.averageOrder), change(d.totals.averageOrder, d.previous.averageOrder)),
      (
        l.dashCancelled,
        count(d.totals.cancelled),
        d.totals.cancelled == 0 ? null : percent(d.totals.cancelled, d.totals.cancelled + d.totals.orders),
      ),
    ];

    final total = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l.dashSales, style: text.titleMedium?.copyWith(color: _soft)),
        ),
        Text(money(d.totals.sales), style: Jz.display(48, color: Colors.white)),
        const SizedBox(height: 4),
        _Comparison(data: d),
      ],
    );
    final stats = Wrap(
      spacing: 32,
      runSpacing: 12,
      children: [
        for (final (label, value, note) in figures)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.bodySmall?.copyWith(color: _soft)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    if (note != null) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(note, style: text.bodySmall?.copyWith(color: _soft)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
      ],
    );

    return Container(
      decoration: BoxDecoration(color: Jz.ink, borderRadius: BorderRadius.circular(Jz.radiusLg)),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: LayoutBuilder(
        builder: (context, c) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (c.maxWidth >= 700)
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: total),
                  stats,
                ],
              )
            else ...[
              total,
              const SizedBox(height: 18),
              stats,
            ],
            const SizedBox(height: 18),
            if (d.totals.orders == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  l.dashNoSales,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: _soft),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    // Two fixed lines, so reading along the columns never moves the chart.
                    child: _table
                        ? const SizedBox.shrink()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reading,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(color: Colors.white),
                              ),
                              Text(
                                readout,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(color: _soft),
                              ),
                            ],
                          ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _table = !_table),
                    tooltip: _table ? l.dashShowChart : l.dashShowTable,
                    color: Colors.white,
                    icon: Icon(_table ? Icons.bar_chart_rounded : Icons.table_rows_outlined, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (_table)
                _SalesTable(points: points, when: when, weekly: weekly)
              else
                StitchChart(
                  // Sewn once per period and branch, not again on every refresh.
                  key: ValueKey('${d.days} ${d.branches.map((b) => b.branchId).join()}'),
                  values: [for (final p in points) p.sales],
                  labels: [
                    for (final (i, p) in points.indexed)
                      d.days == 7
                          ? weekday(context, p.date)
                          : i % (weekly ? 3 : 7) == 0
                          ? shortDate(context, p.date)
                          : null,
                  ],
                  selected: shown,
                  onSelect: (i) => setState(() => _pointed = i),
                  semanticLabel: '${l.dashSales}. $bestText, ${money(points[best].sales)}',
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison({required this.data});
  final Dashboard data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = changePercent(data.totals.sales, data.previous.sales);
    if (p == null) return const SizedBox.shrink();
    final days = '${data.days}';
    return Row(
      children: [
        Icon(
          p > 0
              ? Icons.arrow_upward
              : p < 0
              ? Icons.arrow_downward
              : Icons.drag_handle,
          size: 16,
          color: Jz.saffron,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            p > 0
                ? l.dashUp(days, p)
                : p < 0
                ? l.dashDown(days, -p)
                : l.dashSame(days),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// The chart's numbers, newest first.
class _SalesTable extends StatelessWidget {
  const _SalesTable({required this.points, required this.when, required this.weekly});
  final List<SalesDay> points;
  final String Function(SalesDay p) when;
  final bool weekly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: Colors.white, fontFeatures: const [FontFeature.tabularFigures()]);
    final head = style.copyWith(color: _SalesPanelState._soft);
    TableRow row(String a, String b, String c, TextStyle s) => TableRow(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.14))),
      ),
      children: [
        for (final (i, t) in [a, b, c].indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t, textAlign: i == 0 ? TextAlign.start : TextAlign.end, style: s),
          ),
      ],
    );
    return Table(
      columnWidths: const {0: FlexColumnWidth(2.2), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
      children: [
        row(weekly ? l.dashWeek : l.dashDay, l.dashOrders, l.dashSales, head),
        for (final p in points.reversed) row(when(p), count(p.orders), money(p.sales), style),
      ],
    );
  }
}
