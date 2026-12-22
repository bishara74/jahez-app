import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../l10n/app_localizations.dart';
import 'jahez_mark.dart';
import 'tatreez.dart';
import 'tokens.dart';

/// Menu items and brands that ship with a photo in assets/food (Unsplash License, see CREDITS.md).
const _photos = {
  'tb-musakhan', 'tb-maqluba', 'tb-manakish', 'tb-falafel', 'tb-fatteh', 'tb-lentil', //
  'th-pistachio', 'th-knafeh', 'th-mango', 'th-cone', 'th-shake', 'th-waffle', //
  'zt-qahwa', 'zt-latte', 'zt-mint', 'zt-lemonade', 'zt-croissant', 'zt-cake', //
  'brand-taboon', 'brand-thalj', 'brand-zaytoun',
};

/// Rewards show the dish you get.
const _rewardPhotos = {
  'rw-coffee': 'zt-qahwa',
  'rw-scoop': 'th-pistachio',
  'rw-manakish': 'tb-manakish',
  'rw-meal': 'tb-maqluba',
};

/// The bundled photo for a menu item, reward or `brand-<id>`, if there is one.
String? foodPhoto(String id) {
  final name = _rewardPhotos[id] ?? id;
  return _photos.contains(name) ? 'assets/food/$name.webp' : null;
}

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
    builder: (context, v, _) => Text('$prefix${v.round()}', style: style, textDirection: TextDirection.ltr),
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
    final l = AppLocalizations.of(context);
    final size = compact ? 44.0 : 48.0;
    Widget button(IconData icon, VoidCallback? onTap, String label) => SizedBox(
      width: size,
      height: size,
      child: IconButton(
        onPressed: onTap,
        tooltip: label,
        icon: Icon(icon, size: compact ? 20 : 22),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Jz.surface,
        borderRadius: BorderRadius.circular(Jz.radiusSm),
        border: Border.all(color: Jz.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove, value > min ? () => onChanged(value - 1) : null, l.decrease),
          AnimatedSwitcher(
            duration: Jz.motion(context, 220),
            transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
            child: SizedBox(
              key: ValueKey(value),
              width: compact ? 24 : 36,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          button(Icons.add, value < 20 ? () => onChanged(value + 1) : null, l.increase),
        ],
      ),
    );
  }
}

/// One option of a list where exactly one is chosen (an address, a way to pay).
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final bool selected;
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Jz.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Jz.radiusSm),
        side: BorderSide(color: selected ? Jz.ink : Jz.line, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: selected ? Jz.ink : Jz.muted),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    Text(subtitle, style: text.bodyMedium?.copyWith(color: Jz.muted)),
                  ],
                ),
              ),
              ?trailing,
              const SizedBox(width: 6),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? Jz.pomegranate : Jz.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Short confirmation or error. On a wide window it keeps to a readable width.
SnackBar toast(BuildContext context, String message) {
  final width = MediaQuery.sizeOf(context).width;
  return SnackBar(content: Text(message), width: width >= 640 ? 480 : width - 32);
}

/// Opens [child] as a bottom sheet on phones and as a dialog on wide windows.
Future<T?> showPanel<T>(BuildContext context, Widget child) {
  if (MediaQuery.sizeOf(context).width >= 900) {
    return showDialog<T>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Jz.limestone,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Jz.radiusLg)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(padding: const EdgeInsets.only(top: 24), child: child),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Jz.limestone,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => child,
  );
}

/// An app bar whose back button and title line up with centred content that is
/// [content] wide and padded by [pad], instead of sticking to the window's edge.
AppBar pageBar(BuildContext context, {required double content, double pad = 20, String? title}) {
  final route = ModalRoute.of(context);
  final gutter = ((MediaQuery.sizeOf(context).width - content) / 2).clamp(0.0, double.infinity);
  return AppBar(
    automaticallyImplyLeading: false,
    leadingWidth: gutter + pad + 36,
    titleSpacing: 12,
    leading: route?.canPop != true
        ? null
        : Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SizedBox.square(
              dimension: 48,
              child: route is PageRoute && route.fullscreenDialog ? const CloseButton() : const BackButton(),
            ),
          ),
    title: title == null ? null : Text(title, style: Jz.display(24)),
  );
}

/// Shown while the first data loads. The free server sleeps, so after a few seconds it says why.
class Starting extends StatefulWidget {
  const Starting({super.key});

  @override
  State<Starting> createState() => _StartingState();
}

class _StartingState extends State<Starting> {
  late final Timer _timer = Timer(const Duration(seconds: 4), () => setState(() => _slow = true));
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer; // starts counting
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        // Same place and size as the mark in web/index.html, so it doesn't jump when Flutter takes over.
        const Center(child: JahezMark(size: 72)),
        Align(
          alignment: const Alignment(0, 0.32),
          child: AnimatedOpacity(
            opacity: _slow ? 1 : 0,
            duration: Jz.motion(context, 300),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
                  const SizedBox(height: 14),
                  if (_slow)
                    Text(
                      AppLocalizations.of(context).wakingServer,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Jz.muted),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Plain message for empty and error states, with one action.
class MessageState extends StatelessWidget {
  const MessageState({super.key, required this.motif, required this.title, required this.body, this.action});

  final StitchMotif motif;
  final String title, body;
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
            StitchedIcon(motif: motif),
            const SizedBox(height: 24),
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
