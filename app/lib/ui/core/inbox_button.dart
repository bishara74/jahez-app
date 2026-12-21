import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/jahez_repository.dart';
import '../../l10n/app_localizations.dart';
import '../order/order_tracking_screen.dart';
import 'app_settings.dart';
import 'tokens.dart';

/// Bell with the number of unread notes; opens the inbox.
class InboxButton extends StatelessWidget {
  const InboxButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final unread = context.select<JahezRepository, int>((r) => r.unread);
    return Semantics(
      button: true,
      label: l.inboxUnread(unread),
      excludeSemantics: true,
      onTap: () => showInbox(context),
      child: IconButton(
        tooltip: l.inboxTitle,
        onPressed: () => showInbox(context),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: Jz.line),
          backgroundColor: Jz.surface,
        ),
        icon: Badge(
          isLabelVisible: unread > 0,
          label: Text('$unread'),
          backgroundColor: Jz.pomegranate,
          child: Icon(unread > 0 ? Icons.notifications : Icons.notifications_none, color: Jz.ink),
        ),
      ),
    );
  }
}

Future<void> showInbox(BuildContext context) async {
  final repo = context.read<JahezRepository>();
  // Keep the unread dots for this visit, then mark everything read.
  final notes = repo.inbox;
  repo.markInboxRead();
  final orderId = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Jz.limestone,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => _InboxSheet(notes: notes),
  );
  if (orderId != null && context.mounted) Navigator.of(context).push(OrderTrackingScreen.route(orderId));
}

class _InboxSheet extends StatelessWidget {
  const _InboxSheet({required this.notes});
  final List<InboxNote> notes;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final material = MaterialLocalizations.of(context);
    final now = DateTime.now();
    String when(DateTime t) {
      final local = t.toLocal();
      final time = material.formatTimeOfDay(TimeOfDay.fromDateTime(local));
      final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
      return sameDay ? time : '${material.formatShortMonthDay(local)}, $time';
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(l.inboxTitle, style: Jz.display(24)),
          ),
          if (notes.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              child: Text(l.inboxEmpty, style: text.bodyLarge?.copyWith(color: Jz.muted)),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                itemCount: notes.length,
                separatorBuilder: (_, _) => const Divider(height: 1, indent: 64, color: Jz.line),
                itemBuilder: (context, i) {
                  final n = notes[i];
                  final offer = n.kind == 'offer';
                  return ListTile(
                    onTap: n.orderId == null ? null : () => Navigator.of(context).pop(n.orderId),
                    leading: CircleAvatar(
                      backgroundColor: (offer ? Jz.saffron : Jz.ink).withValues(alpha: 0.14),
                      child: Icon(
                        offer ? Icons.local_offer_outlined : Icons.receipt_long_outlined,
                        color: Jz.ink,
                        size: 20,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(n.titleEn, n.titleAr),
                            style: text.titleSmall?.copyWith(fontWeight: n.read ? FontWeight.w500 : FontWeight.w700),
                          ),
                        ),
                        if (!n.read)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsetsDirectional.only(start: 8),
                            decoration: const BoxDecoration(color: Jz.pomegranate, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr(n.bodyEn, n.bodyAr), style: text.bodyMedium),
                        const SizedBox(height: 2),
                        Text(when(n.createdAt), style: text.bodySmall?.copyWith(color: Jz.muted)),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
