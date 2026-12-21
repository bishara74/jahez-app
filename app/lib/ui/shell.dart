import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/page_url.dart';
import '../data/repositories/jahez_repository.dart';
import '../l10n/app_localizations.dart';
import 'cart/cart_model.dart';
import 'cart/cart_screen.dart';
import 'core/app_settings.dart';
import 'core/jahez_mark.dart';
import 'core/tokens.dart';
import 'core/widgets.dart';
import 'menu/menu_screen.dart';
import 'order/order_tracking_screen.dart';
import 'orders/orders_screen.dart';
import 'rewards/rewards_screen.dart';

/// Top-level layout: bottom navigation on narrow windows, a rail on wide ones.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  /// Set when the card provider's page sent the customer back here (`/?payment=J-1048`). Read once.
  static String? _returningFrom = Uri.base.queryParameters['payment'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = _returningFrom;
    if (id == null || context.read<JahezRepository>().state != LoadState.ready) return;
    _returningFrom = null;
    clearPageQuery();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await context.read<JahezRepository>().confirmPayment(id);
      } catch (_) {}
      if (mounted) Navigator.of(context).push(OrderTrackingScreen.route(id));
    });
  }

  void _openCart() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context).push(CartScreen.route());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();

    if (repo.state == LoadState.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (repo.state == LoadState.error) {
      return Scaffold(
        body: MessageState(
          emoji: '📡',
          title: l.appTitle,
          body: l.errorLoad,
          action: FilledButton(onPressed: repo.load, child: Text(l.retry)),
        ),
      );
    }

    final pages = [
      MenuScreen(onOpenCart: _openCart, onOpenRewards: () => setState(() => _tab = 2)),
      OrdersScreen(onBrowse: () => setState(() => _tab = 0)),
      const RewardsScreen(),
    ];
    final destinations = [
      (Icons.restaurant_menu_outlined, Icons.restaurant_menu, l.menuTab),
      (Icons.receipt_long_outlined, Icons.receipt_long, l.ordersTab),
      (Icons.workspace_premium_outlined, Icons.workspace_premium, l.rewardsTab),
    ];
    final activeOrders = repo.orders.where((o) => o.isActive).length;

    Widget icon(IconData data, int index) => index == 1 && activeOrders > 0
        ? Badge(label: Text('$activeOrders'), backgroundColor: Jz.pomegranate, child: Icon(data))
        : Icon(data);

    final body = Column(
      children: [
        if (repo.isDemo)
          Material(
            color: Jz.saffron.withValues(alpha: 0.22),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: Jz.ink),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l.demoBanner, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: SafeArea(
            top: !repo.isDemo,
            bottom: false,
            child: Stack(
              children: [
                IndexedStack(index: _tab, children: pages),
                if (_tab == 0) _CartBar(onOpen: _openCart),
              ],
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 900) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Jz.surface,
                  indicatorColor: Jz.ink.withValues(alpha: 0.10),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        const JahezMark(size: 44),
                        const SizedBox(height: 6),
                        Text(l.appTitle, style: Jz.display(18, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  destinations: [
                    for (final (i, d) in destinations.indexed)
                      NavigationRailDestination(icon: icon(d.$1, i), selectedIcon: icon(d.$2, i), label: Text(d.$3)),
                  ],
                ),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              for (final (i, d) in destinations.indexed)
                NavigationDestination(icon: icon(d.$1, i), selectedIcon: icon(d.$2, i), label: d.$3),
            ],
          ),
        );
      },
    );
  }
}

/// "View order" bar that slides up from the bottom once the cart has items.
class _CartBar extends StatelessWidget {
  const _CartBar({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartModel>();
    return Positioned(
      left: 0,
      right: 0,
      bottom: 16,
      child: Center(
        // Off screen while the bag is empty, so screen readers should skip it too.
        child: ExcludeSemantics(
          excluding: cart.isEmpty,
          child: AnimatedSlide(
            offset: cart.isEmpty ? const Offset(0, 2) : Offset.zero,
            duration: Jz.motion(context, 380),
            curve: Curves.easeOutCubic,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Material(
                  color: Jz.ink,
                  elevation: 6,
                  shadowColor: Jz.ink.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(Jz.radiusMd),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Jz.radiusMd),
                    onTap: cart.isEmpty ? null : onOpen,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Row(
                        children: [
                          Text(
                            l.viewOrder,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(width: 10),
                          Text(l.items(cart.count), style: const TextStyle(color: Colors.white70)),
                          const Spacer(),
                          Text(
                            shekels(cart.total),
                            style: const TextStyle(color: Jz.saffron, fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
