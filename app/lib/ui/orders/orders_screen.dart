import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../core/tatreez.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';
import '../core/app_settings.dart';
import '../order/order_tracking_screen.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<JahezRepository>();
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();

    if (repo.orders.isEmpty) {
      return MessageState(
        motif: StitchMotif.receipt,
        title: l.noOrders,
        body: l.noOrdersHint,
        action: FilledButton(onPressed: onBrowse, child: Text(l.browseMenu)),
      );
    }
    return RefreshIndicator(
      onRefresh: repo.refreshOrders,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(l.ordersTab, style: Jz.display(32)),
              const SizedBox(height: 16),
              for (final o in repo.orders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: Jz.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Jz.radiusMd),
                      side: const BorderSide(color: Jz.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(OrderTrackingScreen.route(o.id)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            DishStack(lines: o.lines),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.orderNumber(o.id),
                                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    o.lines
                                        .map((i) => '${i.quantity} × ${context.tr(i.nameEn, i.nameAr)}')
                                        .join(context.isArabic ? '، ' : ', '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodyMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      o.isDelivery ? l.delivery : l.pickup,
                                      westernDigits(DateFormat.MMMd(locale).add_jm().format(o.createdAt.toLocal())),
                                    ].join(context.isArabic ? '، ' : ', '),
                                    style: text.bodySmall?.copyWith(color: Jz.muted),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(shekels(o.total), style: text.titleMedium),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: statusColor(o.status).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    orderStatusLabel(l, o),
                                    style: text.labelMedium?.copyWith(
                                      color: statusTextColor(o.status),
                                      fontWeight: FontWeight.w600,
                                    ),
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
            ],
          ),
        ),
      ),
    );
  }
}
