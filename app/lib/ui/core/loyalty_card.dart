import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../l10n/app_localizations.dart';
import 'tatreez.dart';
import 'tokens.dart';
import 'widgets.dart';

String tierLabel(AppLocalizations l, String tier) => switch (tier) {
  'GOLD' => l.tierGOLD,
  'SILVER' => l.tierSILVER,
  _ => l.tierGREEN,
};

/// The app's signature element: a dark olive card with the points balance,
/// tier progress "sewn" in saffron stitches and a tatreez border.
class LoyaltyCard extends StatelessWidget {
  const LoyaltyCard({super.key, required this.account, this.onTap, this.large = false});

  final LoyaltyAccount account;
  final VoidCallback? onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final next = account.nextTier;
    return Material(
      color: Sumac.ink,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Sumac.radiusLg)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24, large ? 28 : 22, 24, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (account.tier) {
                            'GOLD' => Sumac.saffron,
                            'SILVER' => const Color(0xFFC9CFC6),
                            _ => Sumac.sage,
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(tierLabel(l, account.tier), style: text.labelLarge?.copyWith(color: Colors.white70)),
                      const Spacer(),
                      if (onTap != null) const Icon(Icons.chevron_right, color: Colors.white54),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      CountUp(
                        value: account.points,
                        style: Sumac.display(large ? 64 : 48, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Text(l.points, style: text.titleMedium?.copyWith(color: Colors.white70)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StitchProgress(
                    progress: account.tierProgress,
                    size: large ? 16 : 13,
                    color: Sumac.saffron,
                    trackColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    next == null ? l.topTier : l.toNextTier(account.pointsToNextTier, tierLabel(l, next)),
                    style: text.bodyMedium?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Container(
              color: Sumac.inkSoft,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: TatreezBand(height: large ? 30 : 22, color: Sumac.sumac, accent: Sumac.saffron),
            ),
          ],
        ),
      ),
    );
  }
}
