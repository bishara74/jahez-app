import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import 'tokens.dart';

/// Menu items and brands that ship with a photo in assets/food (Unsplash License, see CREDITS.md).
const _photos = {
  'tb-musakhan', 'tb-maqluba', 'tb-manakish', 'tb-falafel', 'tb-fatteh', 'tb-lentil', //
  'th-pistachio', 'th-knafeh', 'th-mango', 'th-cone', 'th-shake', 'th-waffle', //
  'zt-qahwa', 'zt-latte', 'zt-mint', 'zt-lemonade', 'zt-croissant', 'zt-cake', //
  'brand-taboon', 'brand-thalj', 'brand-zaytoun',
};

/// The bundled photo for a menu item id (or `brand-<id>`), if there is one.
String? foodPhoto(String id) => _photos.contains(id) ? 'assets/food/$id.webp' : null;

double _longest(BoxConstraints c, double size, double side) {
  if (size.isFinite) return size;
  var v = side;
  if (c.maxWidth.isFinite && c.maxWidth > v) v = c.maxWidth;
  if (c.maxHeight.isFinite && c.maxHeight > v) v = c.maxHeight;
  return v;
}

/// A dish: its photo when we have one, otherwise its emoji on a tinted tile.
class EmojiTile extends StatelessWidget {
  const EmojiTile({super.key, required this.emoji, required this.color, this.size = 72, this.radius, this.photoId});

  final String emoji;
  final Color color;
  final double size;
  final double? radius;

  /// Menu item id; shows that item's photo when one is bundled.
  final String? photoId;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // size may be infinite to mean "fill the parent"; measure the real box then.
      final side = size.isFinite ? size : (c.biggest.shortestSide.isFinite ? c.biggest.shortestSide : 72.0);
      final r = BorderRadius.circular(radius ?? side * 0.32);
      final fallback = Container(
        width: size.isFinite ? size : null,
        height: size.isFinite ? size : null,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: r),
        child: Text(emoji, style: TextStyle(fontSize: side * 0.5, height: 1)),
      );
      final photo = photoId == null ? null : foodPhoto(photoId!);
      if (photo == null) return fallback;
      return ClipRRect(
        borderRadius: r,
        child: Container(
          width: size.isFinite ? size : null,
          height: size.isFinite ? size : null,
          color: color.withValues(alpha: 0.12),
          child: Image.asset(
            photo,
            fit: BoxFit.cover,
            // Decode at roughly the size it is drawn, not the full file.
            cacheWidth: (_longest(c, size, side) * MediaQuery.devicePixelRatioOf(context)).clamp(64, 900).round(),
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, sync) => sync
                ? child
                : AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 250),
                    child: child,
                  ),
            errorBuilder: (context, error, stack) => fallback,
          ),
        ),
      );
    },
  );
}

/// Up to three dishes of an order as overlapping round photos.
class DishStack extends StatelessWidget {
  const DishStack({super.key, required this.lines, this.size = 44});
  final List<OrderLine> lines;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shown = lines.take(3).toList();
    final step = size * 0.62;
    return SizedBox(
      width: size + step * (shown.length - 1).clamp(0, 2),
      height: size,
      child: Stack(
        children: [
          for (var i = shown.length - 1; i >= 0; i--)
            PositionedDirectional(
              start: step * i,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Jz.surface, width: 2),
                ),
                child: EmojiTile(
                  emoji: shown[i].emoji,
                  photoId: shown[i].menuItemId,
                  color: Jz.saffron,
                  size: size - 4,
                  radius: size,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Counts up (or down) to [value] whenever it changes.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.style, this.duration = 1200, this.prefix = ''});

  final int value;
  final TextStyle style;
  final int duration;
  final String prefix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: Jz.motion(context, duration),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => Text('$prefix${v.round()}', style: style),
  );
}

/// Quantity stepper used on the item screen and in the cart.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.value, required this.onChanged, this.min = 0, this.compact = false});

  final int value;
  final int min;
  final bool compact;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 36.0 : 48.0;
    Widget button(IconData icon, VoidCallback? onTap, String label) => SizedBox(
      width: size,
      height: size,
      child: IconButton(
        onPressed: onTap,
        tooltip: label,
        icon: Icon(icon, size: compact ? 18 : 22),
        style: IconButton.styleFrom(
          backgroundColor: Jz.surface,
          side: const BorderSide(color: Jz.line),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, value > min ? () => onChanged(value - 1) : null, 'Decrease'),
        AnimatedSwitcher(
          duration: Jz.motion(context, 220),
          transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
          child: SizedBox(
            key: ValueKey(value),
            width: compact ? 32 : 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        button(Icons.add, value < 20 ? () => onChanged(value + 1) : null, 'Increase'),
      ],
    );
  }
}

/// Plain message for empty and error states, with one action.
class MessageState extends StatelessWidget {
  const MessageState({super.key, required this.emoji, required this.title, required this.body, this.action});

  final String emoji, title, body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(title, style: Jz.display(24), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Jz.muted),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    ),
  );
}
