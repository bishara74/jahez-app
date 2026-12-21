import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../data/repositories/sumac_repository.dart';
import '../../data/services/sumac_service.dart';
import '../../l10n/app_localizations.dart';
import '../core/app_settings.dart';
import '../core/loyalty_card.dart';
import '../core/tokens.dart';
import '../core/widgets.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  Future<void> _redeem(BuildContext context, Reward reward) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = context.tr(reward.nameEn, reward.nameAr);
    try {
      await context.read<SumacRepository>().redeem(reward);
      messenger.showSnackBar(SnackBar(content: Text(l.redeemedToast(name))));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = context.watch<SumacRepository>();
    final account = repo.loyalty!;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 900;

        final rewards = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.rewardsIntro, style: text.bodyLarge?.copyWith(color: Sumac.muted)),
            const SizedBox(height: 16),
            for (final r in repo.rewards)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Sumac.surface, borderRadius: BorderRadius.circular(Sumac.radiusMd)),
                  child: Row(
                    children: [
                      EmojiTile(emoji: r.emoji, color: Sumac.saffron, size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(r.nameEn, r.nameAr),
                              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(l.pointsBalance(r.cost), style: text.bodyMedium?.copyWith(color: Sumac.muted)),
                          ],
                        ),
                      ),
                      account.points >= r.cost
                          ? FilledButton(
                              onPressed: () => _redeem(context, r),
                              style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
                              child: Text(l.redeem),
                            )
                          : Text(
                              l.needMore(r.cost - account.points),
                              style: text.labelLarge?.copyWith(color: Sumac.muted),
                            ),
                    ],
                  ),
                ),
              ),
          ],
        );

        final history = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.pointsHistory, style: Sumac.display(22)),
            const SizedBox(height: 8),
            for (final e in account.history)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.tr(e.reasonEn, e.reasonAr), style: text.bodyLarge),
                          Text(
                            DateFormat.MMMd(locale).format(e.at.toLocal()),
                            style: text.bodySmall?.copyWith(color: Sumac.muted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      e.points > 0 ? '+${e.points}' : '−${-e.points}',
                      style: text.titleMedium?.copyWith(
                        color: e.points > 0 ? Sumac.ink : Sumac.sumac,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListView(
              padding: EdgeInsets.all(wide ? 32 : 20),
              children: [
                Text(l.rewardsTab, style: Sumac.display(32)),
                const SizedBox(height: 16),
                LoyaltyCard(account: account, large: true),
                const SizedBox(height: 8),
                Text(l.lifetime(account.lifetimePoints), style: text.bodyMedium?.copyWith(color: Sumac.muted)),
                const SizedBox(height: 24),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: rewards),
                      const SizedBox(width: 40),
                      Expanded(flex: 2, child: history),
                    ],
                  )
                else ...[
                  rewards,
                  const SizedBox(height: 24),
                  history,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
