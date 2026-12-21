import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Food is shown as an emoji on a tinted tile instead of photography,
/// so the project ships without any third-party images.
class EmojiTile extends StatelessWidget {
  const EmojiTile({super.key, required this.emoji, required this.color, this.size = 72, this.radius});

  final String emoji;
  final Color color;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // size may be infinite to mean "fill the parent"; measure the real box then.
      final side = size.isFinite ? size : (c.biggest.shortestSide.isFinite ? c.biggest.shortestSide : 72.0);
      return Container(
        width: size.isFinite ? size : null,
        height: size.isFinite ? size : null,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(radius ?? side * 0.32),
        ),
        child: Text(emoji, style: TextStyle(fontSize: side * 0.5, height: 1)),
      );
    },
  );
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
    duration: Sumac.motion(context, duration),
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
          backgroundColor: Sumac.surface,
          side: const BorderSide(color: Sumac.line),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, value > min ? () => onChanged(value - 1) : null, 'Decrease'),
        AnimatedSwitcher(
          duration: Sumac.motion(context, 220),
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
            Text(title, style: Sumac.display(24), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Sumac.muted),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    ),
  );
}
