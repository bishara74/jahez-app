import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../data/services/route_sim.dart';
import '../../data/services/jahez_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import '../order/order_tracking_screen.dart';
import 'card_sheet.dart';
import 'cart_model.dart';
import 'promo_field.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  static Route<void> route() => MaterialPageRoute(builder: (_) => const CartScreen(), fullscreenDialog: true);

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _placing = false;

  Future<void> _place() async {
    final cart = context.read<CartModel>();
    final repo = context.read<JahezRepository>();
    final delivery = cart.fulfillment == Fulfillment.delivery;
    final addressId = cart.addressId ?? repo.addresses.first.id;
    final branchId = delivery
        ? nearestBranch(repo.branches, repo.address(addressId).location).id
        : cart.branchId ?? repo.branches.first.id;
    setState(() => _placing = true);
    try {
      final order = await repo.placeOrder(
        branchId,
        cart.toRequest(),
        cart.redeemPoints,
        fulfillment: cart.fulfillment,
        addressId: delivery ? addressId : null,
        payment: cart.payment,
        promoCode: cart.promo?.code,
      );
      cart.clear();
      final payUrl = order.paymentUrl;
      if (payUrl != null) {
        // Hosted checkout (Lahza): pay on the provider's page, which sends the customer back to ?payment=<id>.
        await launchUrl(Uri.parse(payUrl), webOnlyWindowName: '_self');
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(OrderTrackingScreen.route(order.id));
    } catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e is ApiException ? e.message : AppLocalizations.of(context).errorLoad)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = context.watch<CartModel>();
    final repo = context.watch<JahezRepository>();
    final text = Theme.of(context).textTheme;
    final balance = repo.loyalty?.points ?? 0;
    final maxRedeem = cart.maxRedeemable(balance);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Jz.limestone,
        title: Text(l.yourOrder, style: Jz.display(24)),
      ),
      body: cart.isEmpty
          ? MessageState(
              emoji: '🧺',
              title: l.cartEmpty,
              body: l.cartEmptyHint,
              action: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.browseMenu)),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    for (final line in cart.lines)
                      Dismissible(
                        key: ValueKey(line.item.id),
                        onDismissed: (_) => cart.setQuantity(line, 0),
                        background: Container(
                          alignment: AlignmentDirectional.centerEnd,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          color: Jz.pomegranate.withValues(alpha: 0.12),
                          child: const Icon(Icons.delete_outline, color: Jz.pomegranate),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              EmojiTile(
                                emoji: line.item.emoji,
                                photoId: line.item.id,
                                radius: 14,
                                color: Jz.brandColor(repo.brand(line.item.brandId).color),
                                size: 56,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr(line.item.nameEn, line.item.nameAr),
                                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                                    ),
                                    Text(shekels(line.total), style: text.bodyMedium?.copyWith(color: Jz.muted)),
                                  ],
                                ),
                              ),
                              QuantityStepper(
                                compact: true,
                                value: line.quantity,
                                onChanged: (v) => cart.setQuantity(line, v),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    _FulfillmentToggle(value: cart.fulfillment, onChanged: cart.setFulfillment),
                    const SizedBox(height: 20),
                    AnimatedSize(
                      duration: Jz.motion(context, 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: cart.fulfillment == Fulfillment.delivery
                          ? _DeliveryOptions(cart: cart, repo: repo)
                          : _PickupOptions(cart: cart, repo: repo),
                    ),
                    const SizedBox(height: 24),
                    _PaymentOptions(cart: cart),
                    const SizedBox(height: 24),
                    if (maxRedeem >= 100) ...[
                      Row(
                        children: [
                          Text(l.usePoints, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text('${cart.redeemPoints}', style: text.titleMedium?.copyWith(color: Jz.pomegranate)),
                        ],
                      ),
                      Slider(
                        value: cart.redeemPoints.clamp(0, maxRedeem).toDouble(),
                        max: maxRedeem.toDouble(),
                        divisions: maxRedeem ~/ 100,
                        activeColor: Jz.saffron,
                        label: '${cart.redeemPoints}',
                        onChanged: (v) => cart.setRedeem(v.round()),
                      ),
                      Text(l.usePointsHint(balance), style: text.bodySmall?.copyWith(color: Jz.muted)),
                      const SizedBox(height: 20),
                    ],
                    PromoField(cart: cart),
                    const SizedBox(height: 16),
                    _SummaryRow(label: l.subtotal, value: cart.subtotal),
                    if (cart.discount > 0) _SummaryRow(label: l.discount, value: -cart.discount),
                    if (cart.deliveryFee > 0) _SummaryRow(label: l.deliveryFee, value: cart.deliveryFee),
                    if (cart.promo != null)
                      _SummaryRow(label: l.promoLine(cart.promo!.code), value: -cart.promoDiscount),
                    const Divider(height: 24, color: Jz.line),
                    _SummaryRow(label: l.total, value: cart.total, strong: true),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('✦', style: TextStyle(color: Jz.saffron, fontSize: 18)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            cart.fulfillment == Fulfillment.delivery
                                ? l.pointsOnDelivery(cart.pointsToEarn)
                                : l.earnPoints(cart.pointsToEarn),
                            style: text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _placing ? null : _place,
                      child: _placing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : Text('${l.placeOrder}  ${shekels(cart.total)}'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.strong = false});
  final String label;
  final double value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong ? Jz.display(22) : Theme.of(context).textTheme.bodyLarge?.copyWith(color: Jz.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          TweenAnimationBuilder<double>(
            tween: Tween(end: value),
            duration: Jz.motion(context, 400),
            builder: (_, v, _) => Text(v < 0 ? '−${shekels(-v)}' : shekels(v), style: style),
          ),
        ],
      ),
    );
  }
}

Branch nearestBranch(List<Branch> branches, GeoPoint to) =>
    branches.reduce((a, b) => metresBetween(a.location, to) <= metresBetween(b.location, to) ? a : b);

/// Two-option switch between pickup and delivery, with a sliding thumb.
class _FulfillmentToggle extends StatelessWidget {
  const _FulfillmentToggle({required this.value, required this.onChanged});
  final Fulfillment value;
  final ValueChanged<Fulfillment> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final options = [
      (Fulfillment.pickup, Icons.storefront_outlined, l.pickup),
      (Fulfillment.delivery, Icons.delivery_dining_outlined, l.delivery),
    ];
    final selectedIndex = value == Fulfillment.pickup ? 0 : 1;
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Jz.surface, borderRadius: BorderRadius.circular(Jz.radiusMd)),
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            AnimatedPositionedDirectional(
              duration: Jz.motion(context, 260),
              curve: Curves.easeOutCubic,
              start: selectedIndex * c.maxWidth / 2,
              top: 0,
              bottom: 0,
              width: c.maxWidth / 2,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Jz.ink, borderRadius: BorderRadius.circular(Jz.radiusMd - 4)),
              ),
            ),
            Row(
              children: [
                for (final (i, o) in options.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == selectedIndex,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Jz.radiusMd - 4),
                        onTap: () => onChanged(o.$1),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: Jz.motion(context, 200),
                            style: TextStyle(
                              color: i == selectedIndex ? Colors.white : Jz.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(o.$2, size: 20, color: i == selectedIndex ? Colors.white : Jz.ink),
                                const SizedBox(width: 8),
                                Text(o.$3),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PickupOptions extends StatelessWidget {
  const _PickupOptions({required this.cart, required this.repo});
  final CartModel cart;
  final JahezRepository repo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final selected = cart.branchId ?? repo.branches.first.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.pickupFrom, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in repo.branches)
              ChoiceChip(
                label: Text(context.tr(b.nameEn, b.nameAr)),
                selected: selected == b.id,
                onSelected: (_) => cart.setBranch(b.id),
                selectedColor: Jz.ink,
                labelStyle: TextStyle(color: selected == b.id ? Colors.white : Jz.ink),
                showCheckmark: false,
              ),
          ],
        ),
      ],
    );
  }
}

class _DeliveryOptions extends StatelessWidget {
  const _DeliveryOptions({required this.cart, required this.repo});
  final CartModel cart;
  final JahezRepository repo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final selectedId = cart.addressId ?? repo.addresses.first.id;
    final branch = nearestBranch(repo.branches, repo.address(selectedId).location);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.deliverTo, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        for (final a in repo.addresses)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Jz.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Jz.radiusSm + 2),
                side: BorderSide(color: a.id == selectedId ? Jz.ink : Colors.transparent, width: 2),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(Jz.radiusSm + 2),
                onTap: () => cart.setAddress(a.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(switch (a.id) {
                        'home' => Icons.home_outlined,
                        'work' => Icons.work_outline,
                        _ => Icons.favorite_outline,
                      }, color: a.id == selectedId ? Jz.pomegranate : Jz.muted),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(a.labelEn, a.labelAr),
                              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(context.tr(a.detailEn, a.detailAr), style: text.bodyMedium?.copyWith(color: Jz.muted)),
                          ],
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: a.id == selectedId ? 1 : 0,
                        duration: Jz.motion(context, 200),
                        child: const Icon(Icons.check_circle, color: Jz.ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          l.nearestBranch(context.tr(branch.nameEn, branch.nameAr)),
          style: text.bodySmall?.copyWith(color: Jz.muted),
        ),
      ],
    );
  }
}

/// Card or cash, with the saved card shown and a way to add or change it.
class _PaymentOptions extends StatelessWidget {
  const _PaymentOptions({required this.cart});
  final CartModel cart;

  Future<void> _addCard(BuildContext context) async {
    final card = await showCardSheet(context);
    if (card != null) await cart.saveCard(card);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final card = cart.card;
    final delivery = cart.fulfillment == Fulfillment.delivery;
    Widget option({
      required bool selected,
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
      Widget? trailing,
    }) => Material(
      color: Jz.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Jz.radiusSm),
        side: BorderSide(color: selected ? Jz.ink : Jz.line, width: selected ? 1.6 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              Icon(icon, color: selected ? Jz.ink : Jz.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    Text(subtitle, style: text.bodySmall?.copyWith(color: Jz.muted)),
                  ],
                ),
              ),
              ?trailing,
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? Jz.pomegranate : Jz.line,
              ),
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.paymentTitle, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        option(
          selected: cart.payByCard && card != null,
          icon: Icons.credit_card,
          title: l.payCard,
          subtitle: card?.label ?? l.addCard,
          onTap: () => card == null ? _addCard(context) : cart.setPayByCard(true),
          trailing: card == null ? null : TextButton(onPressed: () => _addCard(context), child: Text(l.changeCard)),
        ),
        const SizedBox(height: 8),
        option(
          selected: !cart.payByCard || card == null,
          icon: Icons.payments_outlined,
          title: l.payCash,
          subtitle: delivery ? l.payCashDelivery : l.payCashPickup,
          onTap: () => cart.setPayByCard(false),
        ),
      ],
    );
  }
}
