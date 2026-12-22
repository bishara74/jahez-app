import 'package:flutter/semantics.dart';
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
    // The order bar on the menu shows it was added; say it for screen readers.
    SemanticsService.sendAnnouncement(
      View.of(context),
      l.addedToOrder(context.tr(item.nameEn, item.nameAr)),
      Directionality.of(context),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final item = widget.item;
    final brand = context.read<JahezRepository>().brand(item.brandId);
    final color = Jz.brandColor(brand.color);
    final text = Theme.of(context).textTheme;

    final rating = context.select<JahezRepository, ItemRating?>((r) => r.ratings[item.id]);
    final photo = EmojiTile(emoji: item.emoji, photoId: item.id, color: color, size: double.infinity, radius: 0);
    final facts = [
      if (rating != null) l.ratingLabel(rating.average.toStringAsFixed(1), rating.count),
      l.kcal(item.calories),
      if (item.popular) l.popular,
    ];
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(brand.nameEn, brand.nameAr),
          style: text.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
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
          spacing: 20,
          runSpacing: 6,
          children: [
            for (final (i, f) in facts.indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (i == 0 && rating != null) ...[
                    const Icon(Icons.star_rounded, size: 18, color: Jz.saffron),
                    const SizedBox(width: 4),
                  ],
                  Text(f, style: text.bodyMedium?.copyWith(color: Jz.muted)),
                ],
              ),
          ],
        ),
      ],
    );
    final order = Row(
      children: [
        QuantityStepper(value: _qty, min: 1, onChanged: (v) => setState(() => _qty = v)),
        const SizedBox(width: 12),
        Expanded(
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
      ],
    );
    final back = IconButton.filled(
      onPressed: () => Navigator.of(context).pop(),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      style: IconButton.styleFrom(
        backgroundColor: Jz.surface,
        foregroundColor: Jz.ink,
        minimumSize: const Size(48, 48),
      ),
      icon: const BackButtonIcon(),
    );

    if (MediaQuery.sizeOf(context).width >= 900) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    back,
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Hero(
                            tag: 'item-${item.id}',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(Jz.radiusLg),
                              child: AspectRatio(aspectRatio: 1, child: photo),
                            ),
                          ),
                        ),
                        const SizedBox(width: 56),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [about, const SizedBox(height: 36), order],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Phones: the photo runs to the edges and the order button stays under the thumb.
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Stack(
                  children: [
                    Hero(
                      tag: 'item-${item.id}',
                      child: AspectRatio(aspectRatio: 1.05, child: photo),
                    ),
                    PositionedDirectional(top: MediaQuery.paddingOf(context).top + 12, start: 16, child: back),
                  ],
                ),
                Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), child: about),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: order),
          ),
        ],
      ),
    );
  }
}
