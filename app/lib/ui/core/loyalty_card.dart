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
  const LoyaltyCard({super.key, required this.account, this.onTap, this.large = false, this.compact = false});

  final LoyaltyAccount account;
  final VoidCallback? onTap;
  final bool large;

  /// The menu's version: the same card, short enough that the food starts on the first screen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final next = account.nextTier;
    final goal = Text(
      next == null ? l.topTier : l.toNextTier(account.pointsToNextTier, tierLabel(l, next)),
      style: text.bodyMedium?.copyWith(color: Colors.white70),
    );
    return Material(
      color: Jz.ink,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(compact ? Jz.radiusMd : Jz.radiusLg)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(20, 14, 20, 14)
                  : EdgeInsets.fromLTRB(24, large ? 28 : 22, 24, 18),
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
                            'GOLD' => Jz.saffron,
                            'SILVER' => const Color(0xFFC9CFC6),
                            _ => Jz.sage,
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(tierLabel(l, account.tier), style: text.labelLarge?.copyWith(color: Colors.white70)),
                      const Spacer(),
                      if (onTap != null) const Icon(Icons.chevron_right, color: Colors.white54),
                    ],
                  ),
                  SizedBox(height: compact ? 4 : 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      CountUp(
                        value: account.points,
                        style: Jz.display(large ? 64 : (compact ? 34 : 48), color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Text(l.points, style: text.titleMedium?.copyWith(color: Colors.white70)),
                      if (compact) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          // Shrinks a little on narrow phones rather than losing its last word.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: goal,
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: compact ? 8 : 14),
                  StitchProgress(
                    progress: account.tierProgress,
                    size: large ? 16 : 12,
                    color: Jz.saffron,
                    trackColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  if (!compact) ...[const SizedBox(height: 10), goal],
                ],
              ),
            ),
            Container(
              color: Jz.inkSoft,
              padding: EdgeInsets.symmetric(vertical: compact ? 5 : 8),
              child: TatreezBand(height: large ? 30 : (compact ? 18 : 22), color: Jz.pomegranate, accent: Jz.saffron),
            ),
          ],
        ),
      ),
    );
  }
}
