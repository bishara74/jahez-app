import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../cart/cart_model.dart';
import '../../data/auth/auth_session.dart';
import '../auth/account_screen.dart';
import '../core/app_settings.dart';
import '../core/cart_button.dart';
import '../core/fly_to_cart.dart';
import '../core/inbox_button.dart';
import '../core/loyalty_card.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import '../assistant/assistant_sheet.dart';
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
  final _search = TextEditingController();
  String _query = '';
  final Set<_Filter> _filters = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(MenuItem m, Map<String, ItemRating> ratings) {
    for (final f in _filters) {
      final ok = switch (f) {
        _Filter.vegetarian => m.tags.contains('vegetarian') || m.tags.contains('vegan'),
        _Filter.under15 => m.price <= 15,
        _Filter.topRated => (ratings[m.id]?.average ?? 0) >= 4.6,
      };
      if (!ok) return false;
    }
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return [
      m.nameEn,
      m.nameAr,
      m.descriptionEn,
      m.descriptionAr,
      m.category,
      ...m.tags,
    ].any((t) => t.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<JahezRepository>();
    final l = AppLocalizations.of(context);
    final brandId = _brandId ?? repo.brands.first.id;
    final brand = repo.brand(brandId);
    final brandItems = repo.menu.where((m) => m.brandId == brandId).toList();
    final categories = brandItems.map((m) => m.category).toSet().toList();
    final searching = _query.isNotEmpty;
    // A search looks across all three brands; filters narrow whatever is showing.
    final pool = searching
        ? repo.menu
        : _category == null
        ? brandItems
        : brandItems.where((m) => m.category == _category).toList();
    final items = pool.where((m) => _matches(m, repo.ratings)).toList();
    final brandColor = Jz.brandColor(brand.color);
    Color colorOf(MenuItem m) => Jz.brandColor(repo.brand(m.brandId).color);
    final user = context.watch<AuthSession>().user;
    void openAccount() => Navigator.of(context).push(AccountScreen.route());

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
            if (!wide && user != null) ...[
              UserAvatar(user: user, onTap: openAccount, tooltip: l.account),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.greeting(repo.loyalty!.customerName.trim().split(' ').first),
                    style: Jz.display(wide ? 36 : 26),
                  ),
                  const SizedBox(height: 2),
                  Text(l.greetingSub, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Jz.muted)),
                ],
              ),
            ),
            if (wide)
              TextButton(
                onPressed: context.read<AppSettings>().toggleLanguage,
                style: TextButton.styleFrom(foregroundColor: Jz.ink, minimumSize: const Size(48, 48)),
                child: Text(l.switchLanguage, style: const TextStyle(fontWeight: FontWeight.w600)),
              )
            else
              IconButton(
                onPressed: context.read<AppSettings>().toggleLanguage,
                tooltip: l.switchLanguage,
                icon: const Icon(Icons.translate, color: Jz.ink),
              ),
            const SizedBox(width: 4),
            const InboxButton(),
            const SizedBox(width: 8),
            CartButton(onPressed: widget.onOpenCart),
            if (wide && user != null) ...[
              const SizedBox(width: 10),
              UserAvatar(user: user, onTap: openAccount, tooltip: l.account),
            ],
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
              padding: EdgeInsets.fromLTRB(pad + gutter, 20, pad + gutter, 0),
              sliver: const SliverToBoxAdapter(child: _AskBar()),
            ),
            if (repo.picks != null && repo.picks!.items.isNotEmpty)
              SliverToBoxAdapter(
                child: _PicksSection(picks: repo.picks!, pad: pad + gutter, wide: wide),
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
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad + gutter, 16, pad + gutter, 0),
              sliver: SliverToBoxAdapter(
                child: _MenuSearch(controller: _search, onChanged: (v) => setState(() => _query = v.trim())),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 60,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(pad + gutter, 12, pad + gutter, 6),
                  children: [
                    if (!searching) ...[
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
                      const Padding(
                        padding: EdgeInsetsDirectional.only(end: 8),
                        child: VerticalDivider(width: 1, indent: 8, endIndent: 8, color: Jz.line),
                      ),
                    ],
                    for (final f in _Filter.values)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: FilterChip(
                          label: Text(switch (f) {
                            _Filter.vegetarian => l.filterVegetarian,
                            _Filter.under15 => l.filterUnder(shekels(15)),
                            _Filter.topRated => l.filterTopRated,
                          }),
                          selected: _filters.contains(f),
                          onSelected: (on) => setState(() => on ? _filters.add(f) : _filters.remove(f)),
                          selectedColor: Jz.ink.withValues(alpha: 0.10),
                          checkmarkColor: Jz.ink,
                          side: BorderSide(color: _filters.contains(f) ? Jz.ink : Jz.line),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (searching || _filters.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad + gutter, 6, pad + gutter, 4),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    items.isEmpty ? l.searchNone : l.searchCount(items.length),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Jz.muted),
                  ),
                ),
              ),
            if (items.isEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad + gutter, 24, pad + gutter, 120),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: TextButton(
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                        _filters.clear();
                      }),
                      child: Text(l.searchClear),
                    ),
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
                  mainAxisExtent: 292,
                ),
                itemCount: items.length,
                itemBuilder: (context, i) =>
                    _MenuCard(item: items[i], color: searching ? colorOf(items[i]) : brandColor),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _Filter { vegetarian, under15, topRated }

class _MenuSearch extends StatelessWidget {
  const _MenuSearch({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: l.searchHint,
        isDense: true,
        filled: true,
        fillColor: Jz.surface,
        prefixIcon: const Icon(Icons.search, color: Jz.muted),
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: l.searchClear,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Jz.radiusSm),
          borderSide: const BorderSide(color: Jz.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Jz.radiusSm),
          borderSide: const BorderSide(color: Jz.line),
        ),
      ),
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
    final photo = foodPhoto('brand-${brand.id}');
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: Jz.motion(context, 300),
        curve: Curves.easeOutCubic,
        height: 92,
        padding: EdgeInsets.all(selected ? 3 : 0),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(Jz.radiusMd + 3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Jz.radiusMd),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photo != null)
                AnimatedScale(
                  scale: selected ? 1.06 : 1,
                  duration: Jz.motion(context, 500),
                  curve: Curves.easeOutCubic,
                  child: Image.asset(photo, fit: BoxFit.cover, cacheWidth: 600),
                )
              else
                ColoredBox(color: color),
              // Darken toward the bottom so the name stays readable on any photo.
              AnimatedContainer(
                duration: Jz.motion(context, 300),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: selected ? 0.05 : 0.25),
                      Colors.black.withValues(alpha: selected ? 0.7 : 0.78),
                    ],
                  ),
                ),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          context.tr(brand.nameEn, brand.nameAr),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.15),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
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
    final rating = context.select<JahezRepository, ItemRating?>((r) => r.ratings[item.id]);
    return Material(
      color: Jz.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Jz.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(ItemScreen.route(item)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Hero(
                      tag: 'item-${item.id}',
                      child: EmojiTile(
                        emoji: item.emoji,
                        photoId: item.id,
                        color: color,
                        size: double.infinity,
                        radius: 0,
                      ),
                    ),
                  ),
                  if (item.soldOut)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Jz.limestone.withValues(alpha: 0.7),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Jz.ink, borderRadius: BorderRadius.circular(10)),
                            child: Text(
                              l.soldOut,
                              style: text.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (item.popular && !item.soldOut)
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Jz.surface,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6)],
                        ),
                        child: Text(
                          l.popular,
                          style: text.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  if (rating != null && !item.soldOut)
                    PositionedDirectional(
                      bottom: 10,
                      start: 10,
                      child: Semantics(
                        label: l.ratingLabel(rating.average.toStringAsFixed(1), rating.count),
                        excludeSemantics: true,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 3, 8, 3),
                          decoration: BoxDecoration(
                            color: Jz.ink.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, size: 14, color: Jz.saffron),
                              const SizedBox(width: 3),
                              Text(
                                rating.average.toStringAsFixed(1),
                                style: text.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                              Text(' (${rating.count})', style: text.labelSmall?.copyWith(color: Colors.white70)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(item.nameEn, item.nameAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr(item.descriptionEn, item.descriptionAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: Jz.muted),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          shekels(item.price),
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Builder(
                        builder: (buttonContext) => IconButton.filled(
                          tooltip: item.soldOut ? l.soldOut : l.add,
                          onPressed: item.soldOut
                              ? null
                              : () {
                                  context.read<CartModel>().add(item);
                                  flyToCart(buttonContext, item.emoji);
                                },
                          style: IconButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
                          icon: const Icon(Icons.add),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Looks like a search field; opens the ordering assistant. The example under the
/// cursor changes every few seconds to show what you can ask.
class _AskBar extends StatefulWidget {
  const _AskBar();

  @override
  State<_AskBar> createState() => _AskBarState();
}

class _AskBarState extends State<_AskBar> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) setState(() => _i++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final examples = [l.askPrompt1, l.askPrompt2, l.askPrompt3, l.askPrompt4];
    final example = examples[_i % examples.length];
    return Material(
      color: Jz.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Jz.radiusMd),
        side: const BorderSide(color: Jz.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showAssistant(context),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_outline_rounded, color: Jz.pomegranate, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.askJahez, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    AnimatedSwitcher(
                      duration: Jz.motion(context, 400),
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: Text(
                        '"$example"',
                        key: ValueKey(example),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(color: Jz.muted),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => showAssistant(context, prompt: example),
                child: Text(l.askTry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PicksSection extends StatelessWidget {
  const _PicksSection({required this.picks, required this.pad, required this.wide});
  final Picks picks;
  final double pad;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cards = [for (final p in picks.items) _PickCard(pick: p)];
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(picks.titleEn, picks.titleAr), style: Jz.display(22)),
                const SizedBox(height: 2),
                Text(
                  picks.source == 'ai' ? l.picksByAi : l.picksByRules,
                  style: text.bodySmall?.copyWith(color: Jz.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (wide)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 14),
                    Expanded(child: cards[i]),
                  ],
                ],
              ),
            )
          else
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pad),
                itemCount: cards.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => SizedBox(width: 290, child: cards[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _PickCard extends StatelessWidget {
  const _PickCard({required this.pick});
  final Pick pick;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<JahezRepository>();
    final item = repo.menu.where((m) => m.id == pick.menuItemId).firstOrNull;
    if (item == null) return const SizedBox.shrink();
    final color = Jz.brandColor(repo.brand(item.brandId).color);
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    return Material(
      color: Jz.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(ItemScreen.route(item)),
        child: SizedBox(
          height: 120,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                EmojiTile(emoji: item.emoji, photoId: item.id, color: color, size: 96, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        context.tr(item.nameEn, item.nameAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(pick.reasonEn, pick.reasonAr),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: Jz.muted, height: 1.35),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(child: Text(shekels(item.price), style: text.labelLarge)),
                          Builder(
                            builder: (buttonContext) => IconButton.filledTonal(
                              tooltip: l.add,
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                context.read<CartModel>().add(item);
                                flyToCart(buttonContext, item.emoji);
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: color.withValues(alpha: 0.14),
                                foregroundColor: color,
                              ),
                              icon: const Icon(Icons.add, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ],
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
