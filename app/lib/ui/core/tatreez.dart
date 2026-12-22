import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Cross-stitch drawing helpers inspired by Palestinian tatreez embroidery.
/// Every mark is an "X" on a square grid, like thread on Aida cloth.
void _stitch(Canvas canvas, Offset topLeft, double cell, Paint paint) {
  final inset = cell * 0.18;
  final a = topLeft + Offset(inset, inset);
  final b = topLeft + Offset(cell - inset, cell - inset);
  final c = topLeft + Offset(cell - inset, inset);
  final d = topLeft + Offset(inset, cell - inset);
  canvas
    ..drawLine(a, b, paint)
    ..drawLine(c, d, paint);
}

/// One repeat of the border motif: a diamond with a centre cross ("eye" motif).
const _motif = [
  '....#....',
  '...#.#...',
  '..#.#.#..',
  '.#.###.#.',
  '#.##.##.#',
  '.#.###.#.',
  '..#.#.#..',
  '...#.#...',
  '....#....',
];

/// A horizontal embroidered band made from repeating diamond motifs.
class TatreezBand extends StatelessWidget {
  const TatreezBand({super.key, this.height = 36, required this.color, this.accent});

  final double height;
  final Color color;
  final Color? accent;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(painter: _BandPainter(color, accent ?? color)),
  );
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.color, this.accent);
  final Color color, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.height / _motif.length;
    final main = Paint()
      ..color = color
      ..strokeWidth = math.max(1.2, cell * 0.22)
      ..strokeCap = StrokeCap.round;
    final centre = Paint()
      ..color = accent
      ..strokeWidth = main.strokeWidth
      ..strokeCap = StrokeCap.round;
    final repeatWidth = (_motif.first.length + 1) * cell;
    for (double x = 0; x < size.width; x += repeatWidth) {
      for (var r = 0; r < _motif.length; r++) {
        for (var c = 0; c < _motif[r].length; c++) {
          if (_motif[r][c] != '#') continue;
          final isCentre = (r - 4).abs() + (c - 4).abs() <= 1;
          _stitch(canvas, Offset(x + c * cell, r * cell), cell, isCentre ? centre : main);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.color != color || old.accent != accent;
}

/// One saffron stitch, the app's sign for points.
class StitchMark extends StatelessWidget {
  const StitchMark({super.key, this.size = 14, this.color = Jz.saffron});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPainter(color));
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => _stitch(
    canvas,
    Offset.zero,
    size.width,
    Paint()
      ..color = color
      ..strokeWidth = size.width * 0.24
      ..strokeCap = StrokeCap.round,
  );

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

/// Pictures for empty and error states, charted like a cross-stitch pattern:
/// `#` is the main thread, `o` the accent.
enum StitchMotif {
  receipt([
    '#########',
    '#.......#',
    '#.ooooo.#',
    '#.......#',
    '#.ooo...#',
    '#.......#',
    '#.ooooo.#',
    '#.......#',
    '#.#.#.#.#',
    '.#.#.#.#.',
  ]),
  bag([
    '...###...',
    '..#...#..',
    '#########',
    '#.......#',
    '#...o...#',
    '#..ooo..#',
    '#.ooooo.#',
    '#..ooo..#',
    '#...o...#',
    '#########',
  ]),
  offline(['..#####..', '.#.....#.', '#..###..#', '..#...#..', '.........', '....o....', '...ooo...', '....o....']);

  const StitchMotif(this.rows);
  final List<String> rows;
}

class StitchedIcon extends StatelessWidget {
  const StitchedIcon({super.key, required this.motif, this.cell = 9});
  final StitchMotif motif;
  final double cell;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(motif.rows.first.length * cell, motif.rows.length * cell),
    painter: _MotifPainter(motif, cell),
  );
}

class _MotifPainter extends CustomPainter {
  const _MotifPainter(this.motif, this.cell);
  final StitchMotif motif;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    Paint thread(Color c) => Paint()
      ..color = c
      ..strokeWidth = cell * 0.24
      ..strokeCap = StrokeCap.round;
    final main = thread(Jz.ink), accent = thread(Jz.pomegranate);
    for (final (r, row) in motif.rows.indexed) {
      for (var c = 0; c < row.length; c++) {
        if (row[c] == '.') continue;
        _stitch(canvas, Offset(c * cell, r * cell), cell, row[c] == 'o' ? accent : main);
      }
    }
  }

  @override
  bool shouldRepaint(_MotifPainter old) => old.motif != motif || old.cell != cell;
}

/// Progress shown as a row of cross-stitches that get "sewn" as progress grows.
/// Used for loyalty tier progress and order status.
class StitchProgress extends StatelessWidget {
  const StitchProgress({
    super.key,
    required this.progress,
    this.stitches = 24,
    this.size = 14,
    required this.color,
    required this.trackColor,
    this.duration = const Duration(milliseconds: 1400),
  });

  final double progress;
  final int stitches;
  final double size;
  final Color color, trackColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => LayoutBuilder(
        builder: (context, c) {
          final n = c.maxWidth.isFinite ? math.max(6, (c.maxWidth / size).floor()) : stitches;
          return SizedBox(
            height: size,
            width: c.maxWidth.isFinite ? c.maxWidth : n * size,
            child: CustomPaint(
              painter: _StitchRowPainter(value, n, color, trackColor, Directionality.of(context) == TextDirection.rtl),
            ),
          );
        },
      ),
    );
  }
}

class _StitchRowPainter extends CustomPainter {
  _StitchRowPainter(this.value, this.count, this.color, this.track, this.rtl);
  final double value;
  final int count;
  final Color color, track;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / count;
    final s = math.min(cell, size.height);
    final filled = value * count;
    for (var i = 0; i < count; i++) {
      final x = rtl ? size.width - (i + 1) * cell : i * cell;
      final t = (filled - i).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = Color.lerp(track, color, t)!
        ..strokeWidth = s * (0.14 + 0.08 * t)
        ..strokeCap = StrokeCap.round;
      _stitch(canvas, Offset(x + (cell - s) / 2, (size.height - s) / 2), s, paint);
    }
  }

  @override
  bool shouldRepaint(_StitchRowPainter old) => old.value != value || old.count != count || old.rtl != rtl;
}
