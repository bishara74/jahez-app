import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Key of the cart button; the flying dish lands on it.
final cartButtonKey = GlobalKey();

/// Animates a small photo of [item] from the widget at [fromContext] to the cart button along an arc.
void flyToCart(BuildContext fromContext, MenuItem item) {
  final overlay = Overlay.maybeOf(fromContext, rootOverlay: true);
  final from = fromContext.findRenderObject() as RenderBox?;
  final to = cartButtonKey.currentContext?.findRenderObject() as RenderBox?;
  if (overlay == null || from == null || to == null || !to.attached) return;
  if (Jz.motion(fromContext, 1) == Duration.zero) return;

  final start = from.localToGlobal(from.size.center(Offset.zero));
  final end = to.localToGlobal(to.size.center(Offset.zero));
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flight(start: start, end: end, item: item, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _Flight extends StatefulWidget {
  const _Flight({required this.start, required this.end, required this.item, required this.onDone});
  final Offset start, end;
  final MenuItem item;
  final VoidCallback onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 650))
    ..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInCubic.transform(_c.value);
        final control = Offset((widget.start.dx + widget.end.dx) / 2, widget.start.dy - 160);
        // Quadratic Bézier from start to end through a raised control point.
        final p = widget.start * ((1 - t) * (1 - t)) + control * (2 * (1 - t) * t) + widget.end * (t * t);
        final scale = 1.6 - t * 1.1;
        return Stack(
          children: [
            Positioned(
              left: p.dx - 20,
              top: p.dy - 20,
              child: Transform.scale(
                scale: scale,
                child: EmojiTile(
                  emoji: widget.item.emoji,
                  photoId: widget.item.id,
                  color: Jz.saffron,
                  size: 40,
                  radius: 20,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
