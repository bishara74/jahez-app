import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../cart/cart_model.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';

class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.item});
  final MenuItem item;

  static Route<void> route(MenuItem item) => PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 450),
    reverseTransitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => ItemScreen(item: item),
    transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  );

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  int _qty = 1;

  void _add() {
    final l = AppLocalizations.of(context);
    final item = widget.item;
    context.read<CartModel>().add(item, _qty);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.addedToOrder(context.tr(item.nameEn, item.nameAr)))));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final item = widget.item;
    final brand = context.read<JahezRepository>().brand(item.brandId);
    final color = Jz.brandColor(brand.color);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Jz.limestone,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton.filledTonal(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                          icon: const BackButtonIcon(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Hero(
                        tag: 'item-${item.id}',
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: EmojiTile(
                            emoji: item.emoji,
                            photoId: item.id,
                            color: color,
                            size: double.infinity,
                            radius: Jz.radiusLg,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        context.tr(brand.nameEn, brand.nameAr),
                        style: text.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(context.tr(item.nameEn, item.nameAr), style: Jz.display(34)),
                      const SizedBox(height: 10),
                      Text(
                        context.tr(item.descriptionEn, item.descriptionAr),
                        style: text.bodyLarge?.copyWith(color: Jz.muted, height: 1.5),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            label: Text(l.kcal(item.calories)),
                            side: const BorderSide(color: Jz.line),
                          ),
                          if (item.popular)
                            Chip(
                              label: Text(l.popular),
                              backgroundColor: color.withValues(alpha: 0.12),
                              side: BorderSide.none,
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Text(l.quantity, style: text.titleMedium),
                          const Spacer(),
                          QuantityStepper(value: _qty, min: 1, onChanged: (v) => setState(() => _qty = v)),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: item.soldOut ? null : _add,
                      child: item.soldOut
                          ? Text(l.soldOut)
                          : AnimatedSwitcher(
                              duration: Jz.motion(context, 200),
                              child: Text(l.addToOrder(shekels(item.price * _qty)), key: ValueKey(_qty)),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
