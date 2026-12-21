import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The Jahez mark: a check mark ("ready", جاهز) sewn in saffron cross-stitches
/// on an olive tile. Drawn in code so it stays crisp at any size.
class JahezMark extends StatelessWidget {
  const JahezMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MarkPainter()),
  );
}

/// Stitch cells (column, row) on a 9 x 9 grid.
const markCells = [(1, 4), (2, 5), (3, 6), (4, 5), (5, 4), (6, 3), (7, 2)];

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width * 0.26));
    canvas.drawRRect(r, Paint()..color = Jz.ink);
    final cell = size.width / 9;
    final stitch = Paint()
      ..color = Jz.saffron
      ..strokeWidth = cell * 0.3
      ..strokeCap = StrokeCap.round;
    final inset = cell * 0.16;
    for (final (c, row) in markCells) {
      final o = Offset(c * cell, row * cell);
      canvas
        ..drawLine(o + Offset(inset, inset), o + Offset(cell - inset, cell - inset), stitch)
        ..drawLine(o + Offset(cell - inset, inset), o + Offset(inset, cell - inset), stitch);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mark plus wordmark, used in the navigation rail and headers.
class JahezLogo extends StatelessWidget {
  const JahezLogo({super.key, this.size = 32, required this.label});
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      JahezMark(size: size),
      SizedBox(width: size * 0.3),
      Text(
        label,
        style: Jz.display(size * 0.72, color: Jz.ink, weight: FontWeight.w700),
      ),
    ],
  );
}
