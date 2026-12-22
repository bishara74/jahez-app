import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';

/// How the dashboard writes numbers, dates and times, in both languages.
/// Digits stay Western in Arabic, as in the rest of the app.
final _whole = NumberFormat('#,##0', 'en');

String count(num v) => _whole.format(v);

String money(double v) => '₪${_whole.format(v)}';

/// "13%", or "<1%" for something too small to round up.
String percent(num part, num whole) {
  if (whole == 0 || part == 0) return '0%';
  final p = part * 100 / whole;
  return p < 1 ? ltr('<1%') : '${p.round()}%';
}

/// "+4%" against [before], or null when there is nothing to compare with.
String? change(double now, double before) {
  final p = changePercent(now, before);
  if (p == null) return null;
  return ltr(p > 0 ? '+$p%' : '${p < 0 ? '−' : ''}${p.abs()}%');
}

int? changePercent(double now, double before) => before == 0 ? null : ((now - before) * 100 / before).round();

/// Sales and orders in one line, kept in reading order in Arabic too.
String salesAndOrders(BuildContext context, AppLocalizations l, double sales, int orders) =>
    '${ltr(money(sales))}${context.isArabic ? '،' : ','} ${l.dashOrderCount(orders)}';

/// Keeps a sign in front of its number inside Arabic text.
String ltr(String s) => '\u2066$s\u2069';

/// Whole minutes from ten minutes up; below that seconds matter too.
String duration(AppLocalizations l, int seconds) => seconds >= 600 || seconds % 60 == 0
    ? l.dashMinutes((seconds / 60).round())
    : l.dashMinSec(seconds ~/ 60, seconds % 60);

/// Rounds stages to minutes so that they still add up to their rounded total.
List<int> wholeMinutes(List<int> stages) {
  if (stages.fold(0, (a, b) => a + b) < 600) return stages;
  final out = <int>[];
  var sum = 0;
  for (final s in stages) {
    final before = (sum / 60).round();
    sum += s;
    out.add(((sum / 60).round() - before) * 60);
  }
  return out;
}

String shortDate(BuildContext context, DateTime d) => _date(context, 'd MMM', d);
String weekday(BuildContext context, DateTime d) => _date(context, 'EEE', d);
String dayAndDate(BuildContext context, DateTime d) => _date(context, 'EEEE d MMM', d);
String dateRange(BuildContext context, DateTime from, DateTime to) =>
    '${shortDate(context, from)} – ${shortDate(context, to)}';

String _date(BuildContext context, String pattern, DateTime d) =>
    (DateFormat(pattern, Localizations.localeOf(context).languageCode)..useNativeDigits = false).format(d);

/// Evenly spaced round numbers from zero to just above [max].
List<double> axisTicks(double max) {
  if (max <= 0) return const [0, 1];
  final rough = max / 4;
  final unit = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
  final step = [1, 2, 2.5, 5, 10].map((m) => m * unit).firstWhere((s) => s >= rough);
  return [for (var i = 0; i <= (max / step).ceil(); i++) i * step];
}
