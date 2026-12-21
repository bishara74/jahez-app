import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../cart/cart_model.dart';
import '../core/app_settings.dart';
import '../core/cart_button.dart';
import '../core/fly_to_cart.dart';
import '../core/jahez_mark.dart';
import '../core/loyalty_card.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import '../item/item_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.onOpenCart, required this.onOpenRewards});
  final VoidCallback onOpenCart;
  final VoidCallback onOpenRewards;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String? _brandId;
  String? _category;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<JahezRepository>();
    final l = AppLocalizations.of(context);
    final brandId = _brandId ?? repo.brands.first.id;
    final brand = repo.brand(brandId);
    final brandItems = repo.menu.where((m) => m.brandId == brandId).toList();
    final categories = brandItems.map((m) => m.category).toSet().toList();
    final items = _category == null ? brandItems : brandItems.where((m) => m.category == _category).toList();
    final brandColor = Jz.brandColor(brand.color);

    return LayoutBuilder(
      builder: (context, outer) {
        // Keep lines and grids readable on very wide desktop windows.
        final c = outer.copyWith(maxWidth: outer.maxWidth.clamp(0, 1240).toDouble());
        final gutter = (outer.maxWidth - c.maxWidth) / 2;
        final wide = c.maxWidth >= 900;
        final pad = wide ? 32.0 : 20.0;
        final columns = (c.maxWidth / 240).floor().clamp(2, 4);

        final header = Row(
          children: [
            if (!wide) ...[const JahezMark(size: 44), const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.greeting(repo.loyalty!.customerName), style: Jz.display(wide ? 36 : 28)),
                  const SizedBox(height: 2),
                  Text(l.greetingSub, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Jz.muted)),
                ],
              ),
            ),
            TextButton(
              onPressed: context.read<AppSettings>().toggleLanguage,
              style: TextButton.styleFrom(foregroundColor: Jz.ink, minimumSize: const Size(48, 48)),
              child: Text(l.switchLanguage, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 4),
            CartButton(onPressed: widget.onOpenCart),
          ],
        );

        final loyalty = LoyaltyCard(account: repo.loyalty!, onTap: widget.onOpenRewards);

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad + gutter, pad, pad + gutter, 0),
              sliver: SliverToBoxAdapter(
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Padding(padding: const EdgeInsets.only(bottom: 24), child: header),
                          ),
                          const SizedBox(width: 32),
                          Expanded(flex: 4, child: loyalty),
                        ],
                      )
                    : Column(children: [header, const SizedBox(height: 20), loyalty]),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad + gutter, 28, pad + gutter, 0),
              sliver: SliverToBoxAdapter(
                child: _BrandSwitcher(
                  brands: repo.brands,
                  selected: brandId,
                  onSelect: (id) => setState(() {
                    _brandId = id;
                    _category = null;
                  }),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 64,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(pad + gutter, 14, pad + gutter, 8),
                  children: [
                    for (final cat in [null, ...categories])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(cat == null ? l.all : _categoryLabel(context, cat)),
                          selected: _category == cat,
                          onSelected: (_) => setState(() => _category = cat),
                          selectedColor: brandColor.withValues(alpha: 0.16),
                          side: BorderSide(color: _category == cat ? brandColor : Jz.line),
                          showCheckmark: false,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad + gutter, 8, pad + gutter, 120),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  mainAxisExtent: 248,
                ),
                itemCount: items.length,
                itemBuilder: (context, i) => _MenuCard(item: items[i], color: brandColor),
              ),
            ),
          ],
        );
      },
    );
  }
}

String _categoryLabel(BuildContext context, String category) => context.isArabic
    ? const {
            'Mains': 'أطباق رئيسية',
            'Bakery': 'مخبوزات',
            'Soups': 'شوربات',
            'Ice cream': 'بوظة',
            'Sweets': 'حلويات',
            'Drinks': 'مشروبات',
            'Coffee': 'قهوة',
            'Tea': 'شاي',
            'Cold drinks': 'مشروبات باردة',
            'Bites': 'لقمات',
          }[category] ??
          category
    : category;

class _BrandSwitcher extends StatelessWidget {
  const _BrandSwitcher({required this.brands, required this.selected, required this.onSelect});
  final List<Brand> brands;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final current = brands.firstWhere((b) => b.id == selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final b in brands) ...[
              Expanded(
                child: _BrandTab(brand: b, selected: b.id == selected, onTap: () => onSelect(b.id)),
              ),
              if (b != brands.last) const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: Jz.motion(context, 250),
          child: Text(
            context.tr(current.taglineEn, current.taglineAr),
            key: ValueKey(current.id),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Jz.muted),
          ),
        ),
      ],
    );
  }
}

class _BrandTab extends StatelessWidget {
  const _BrandTab({required this.brand, required this.selected, required this.onTap});
  final Brand brand;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Jz.brandColor(brand.color);
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: Jz.motion(context, 300),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? color : Jz.surface,
          borderRadius: BorderRadius.circular(Jz.radiusMd),
          border: Border.all(color: selected ? color : Jz.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Jz.radiusMd),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: Column(
                children: [
                  AnimatedScale(
                    scale: selected ? 1.15 : 1,
                    duration: Jz.motion(context, 300),
                    curve: Curves.easeOutBack,
                    child: Text(brand.emoji, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(brand.nameEn, brand.nameAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: selected ? Colors.white : Jz.ink, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item, required this.color});
  final MenuItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      color: Jz.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(ItemScreen.route(item)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Hero(
                        tag: 'item-${item.id}',
                        child: EmojiTile(emoji: item.emoji, color: color, size: double.infinity, radius: 16),
                      ),
                    ),
                    if (item.popular)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: Jz.surface, borderRadius: BorderRadius.circular(10)),
                          child: Text(
                            l.popular,
                            style: text.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(item.nameEn, item.nameAr),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(shekels(item.price), style: text.titleSmall?.copyWith(color: Jz.muted)),
                  ),
                  Builder(
                    builder: (buttonContext) => IconButton.filledTonal(
                      tooltip: l.add,
                      onPressed: () {
                        context.read<CartModel>().add(item);
                        flyToCart(buttonContext, item.emoji);
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: color.withValues(alpha: 0.14),
                        foregroundColor: color,
                      ),
                      icon: const Icon(Icons.add),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
