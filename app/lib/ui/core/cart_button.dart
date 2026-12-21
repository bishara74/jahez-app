import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../cart/cart_model.dart';
import 'fly_to_cart.dart';
import 'tokens.dart';

/// Bag icon with a count badge that pops each time something is added.
class CartButton extends StatefulWidget {
  const CartButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  State<CartButton> createState() => _CartButtonState();
}

class _CartButtonState extends State<CartButton> with SingleTickerProviderStateMixin {
  late final _bounce = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  int _last = 0;

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final count = context.watch<CartModel>().count;
    if (count > _last && Jz.motion(context, 1) != Duration.zero) {
      // Wait for the flying emoji to land before popping.
      Future.delayed(const Duration(milliseconds: 560), () {
        if (mounted) _bounce.forward(from: 0);
      });
    }
    _last = count;
    return Semantics(
      button: true,
      label: '${l.yourOrder}, ${l.items(count)}',
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: AnimatedBuilder(
        animation: _bounce,
        builder: (context, child) {
          final t = _bounce.value;
          final scale = 1 + 0.28 * Curves.elasticOut.transform(t) * (1 - t);
          return Transform.scale(scale: scale, child: child);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton.filled(
              key: cartButtonKey,
              onPressed: widget.onPressed,
              tooltip: l.yourOrder,
              style: IconButton.styleFrom(backgroundColor: Jz.ink, minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
            ),
            PositionedDirectional(
              top: -4,
              end: -4,
              child: AnimatedScale(
                scale: count > 0 ? 1 : 0,
                duration: Jz.motion(context, 240),
                curve: Curves.easeOutBack,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Jz.saffron,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: Jz.limestone, width: 2),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Jz.ink),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
