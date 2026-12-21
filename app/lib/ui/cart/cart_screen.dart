import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/sumac_repository.dart';
import '../../data/services/sumac_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import '../order/order_tracking_screen.dart';
import 'cart_model.dart';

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
    final repo = context.read<SumacRepository>();
    final branchId = cart.branchId ?? repo.branches.first.id;
    setState(() => _placing = true);
    try {
      final order = await repo.placeOrder(branchId, cart.toRequest(), cart.redeemPoints);
      cart.clear();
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
    final repo = context.watch<SumacRepository>();
    final text = Theme.of(context).textTheme;
    final balance = repo.loyalty?.points ?? 0;
    final maxRedeem = cart.maxRedeemable(balance);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Sumac.limestone,
        title: Text(l.yourOrder, style: Sumac.display(24)),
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
                          color: Sumac.sumac.withValues(alpha: 0.12),
                          child: const Icon(Icons.delete_outline, color: Sumac.sumac),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              EmojiTile(
                                emoji: line.item.emoji,
                                color: Sumac.brandColor(repo.brand(line.item.brandId).color),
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
                                    Text(shekels(line.total), style: text.bodyMedium?.copyWith(color: Sumac.muted)),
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
                    Text(l.pickupFrom, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final b in repo.branches)
                          ChoiceChip(
                            label: Text(context.tr(b.nameEn, b.nameAr)),
                            selected: (cart.branchId ?? repo.branches.first.id) == b.id,
                            onSelected: (_) => cart.setBranch(b.id),
                            selectedColor: Sumac.ink,
                            labelStyle: TextStyle(
                              color: (cart.branchId ?? repo.branches.first.id) == b.id ? Colors.white : Sumac.ink,
                            ),
                            showCheckmark: false,
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (maxRedeem >= 100) ...[
                      Row(
                        children: [
                          Text(l.usePoints, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text('${cart.redeemPoints}', style: text.titleMedium?.copyWith(color: Sumac.sumac)),
                        ],
                      ),
                      Slider(
                        value: cart.redeemPoints.clamp(0, maxRedeem).toDouble(),
                        max: maxRedeem.toDouble(),
                        divisions: maxRedeem ~/ 100,
                        activeColor: Sumac.saffron,
                        label: '${cart.redeemPoints}',
                        onChanged: (v) => cart.setRedeem(v.round()),
                      ),
                      Text(l.usePointsHint(balance), style: text.bodySmall?.copyWith(color: Sumac.muted)),
                      const SizedBox(height: 20),
                    ],
                    _SummaryRow(label: l.subtotal, value: cart.subtotal),
                    if (cart.discount > 0) _SummaryRow(label: l.discount, value: -cart.discount),
                    const Divider(height: 24, color: Sumac.line),
                    _SummaryRow(label: l.total, value: cart.total, strong: true),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('✦', style: TextStyle(color: Sumac.saffron, fontSize: 18)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(l.earnPoints(cart.pointsToEarn), style: text.bodyMedium)),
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
    final style = strong ? Sumac.display(22) : Theme.of(context).textTheme.bodyLarge?.copyWith(color: Sumac.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          TweenAnimationBuilder<double>(
            tween: Tween(end: value),
            duration: Sumac.motion(context, 400),
            builder: (_, v, _) => Text(v < 0 ? '−${shekels(-v)}' : shekels(v), style: style),
          ),
        ],
      ),
    );
  }
}
