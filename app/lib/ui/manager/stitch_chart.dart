import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/tokens.dart';
import 'figures.dart';

/// Columns sewn in cross-stitch: the taller the column, the more stitches. Point at, drag over or arrow through
/// the columns to read each one; [selected] is drawn in a lighter thread.
class StitchChart extends StatefulWidget {
  const StitchChart({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelect,
    required this.semanticLabel,
    this.height = 220,
  });

  final List<double> values;

  /// Text under each column; null leaves it blank.
  final List<String?> labels;
  final int? selected;

  /// The column under the pointer, or null once it leaves.
  final ValueChanged<int?> onSelect;
  final String semanticLabel;
  final double height;

  @override
  State<StitchChart> createState() => _StitchChartState();
}

class _StitchChartState extends State<StitchChart> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(color: Colors.white.withValues(alpha: 0.78));
    final ticks = axisTicks(widget.values.fold(0, math.max));
    final n = widget.values.length;

    TextPainter paintText(String s) => TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: Directionality.of(context),
    )..layout();
    final tickText = [for (final t in ticks) paintText(money(t))];
    final axis = tickText.map((t) => t.width).fold(0.0, math.max) + 10;

    return LayoutBuilder(
      builder: (context, c) {
        final slot = (c.maxWidth - axis) / n;
        int at(Offset p) {
          final x = rtl ? c.maxWidth - axis - p.dx : p.dx - axis;
          return (x / slot).floor().clamp(0, n - 1);
        }

        void move(int by) => widget.onSelect(((widget.selected ?? n - 1) + by).clamp(0, n - 1));

        return Semantics(
          label: widget.semanticLabel,
          image: true,
          child: Focus(
            onFocusChange: (f) => setState(() => _focused = f),
            onKeyEvent: (_, e) {
              if (e is KeyUpEvent) return KeyEventResult.ignored;
              if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
                move(rtl ? 1 : -1);
              } else if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
                move(rtl ? -1 : 1);
              } else {
                return KeyEventResult.ignored;
              }
              return KeyEventResult.handled;
            },
            child: MouseRegion(
              onHover: (e) => widget.onSelect(at(e.localPosition)),
              onExit: (_) => widget.onSelect(null),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => widget.onSelect(at(d.localPosition)),
                onHorizontalDragUpdate: (d) => widget.onSelect(at(d.localPosition)),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: Border.all(color: _focused ? Jz.saffron : Colors.transparent, width: 2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Jz.motion(context, 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, sewn, _) => CustomPaint(
                      size: Size(c.maxWidth, widget.height),
                      painter: _StitchChartPainter(
                        values: widget.values,
                        ticks: ticks,
                        tickText: tickText,
                        labels: [for (final s in widget.labels) s == null ? null : paintText(s)],
                        axis: axis,
                        selected: widget.selected,
                        sewn: sewn,
                        rtl: rtl,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StitchChartPainter extends CustomPainter {
  _StitchChartPainter({
    required this.values,
    required this.ticks,
    required this.tickText,
    required this.labels,
    required this.axis,
    required this.selected,
    required this.sewn,
    required this.rtl,
  });

  final List<double> values, ticks;
  final List<TextPainter> tickText;
  final List<TextPainter?> labels;
  final double axis, sewn;
  final int? selected;
  final bool rtl;

  static const _top = 8.0, _bottom = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = size.height - _top - _bottom;
    final base = _top + plot;
    double mirror(double x, [double width = 0]) => rtl ? size.width - x - width : x;

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    for (var i = 0; i < ticks.length; i++) {
      final y = base - plot * ticks[i] / ticks.last;
      canvas.drawLine(Offset(mirror(axis), y), Offset(mirror(size.width), y), grid);
      final t = tickText[i];
      t.paint(canvas, Offset(mirror(axis - 8 - t.width, t.width), y - t.height / 2));
    }

    final slot = (size.width - axis) / values.length;
    // Stitches about 8 px wide, up to four side by side, with air between columns.
    final across = (slot * 0.75 / 8).floor().clamp(1, 4);
    final cell = math.min(8.0, slot * 0.86 / across);
    final rows = (plot / cell).floor();
    final perStitch = ticks.last / (rows * across);

    for (var i = 0; i < values.length; i++) {
      final paint = Paint()
        ..color = i == selected ? Colors.white : Jz.saffron
        ..strokeWidth = math.max(1.3, cell * 0.24)
        ..strokeCap = StrokeCap.round;
      var stitches = (values[i] / perStitch * sewn).round();
      if (values[i] > 0 && sewn == 1) stitches = math.max(1, stitches);
      final left = axis + slot * i + (slot - cell * across) / 2;
      for (var s = 0; s < stitches; s++) {
        final x = mirror(left + (s % across) * cell, cell);
        final y = base - (s ~/ across + 1) * (plot / rows);
        final inset = cell * 0.16;
        canvas
          ..drawLine(Offset(x + inset, y + inset), Offset(x + cell - inset, y + cell - inset), paint)
          ..drawLine(Offset(x + cell - inset, y + inset), Offset(x + inset, y + cell - inset), paint);
      }
      final label = labels[i];
      if (label != null) {
        final x = (axis + slot * (i + 0.5) - label.width / 2).clamp(axis, size.width - label.width);
        label.paint(canvas, Offset(mirror(x, label.width), base + 7));
      }
    }
  }

  @override
  bool shouldRepaint(_StitchChartPainter old) => true;
}
