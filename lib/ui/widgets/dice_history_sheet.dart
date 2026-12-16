import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';

/// Live Fairness Verification sheet displaying cryptographic RNG status,
/// 1-6 face frequency distribution, and full chronological roll log.
class DiceHistorySheet extends StatelessWidget {
  const DiceHistorySheet({
    super.key,
    required this.state,
    required this.title,
    required this.fairnessSubtitle,
    required this.distributionTitle,
    required this.recentRollsTitle,
    required this.noRollsYet,
    required this.tripleSixCancelledLabel,
  });

  final GameState state;
  final String title;
  final String fairnessSubtitle;
  final String distributionTitle;
  final String recentRollsTitle;
  final String noRollsYet;
  final String tripleSixCancelledLabel;

  @override
  Widget build(BuildContext context) {
    final dist = state.diceDistribution;
    final total = state.diceHistory.length;
    final maxCount = dist.values.fold<int>(1, (a, b) => a > b ? a : b);

    return Container(
      decoration: const BoxDecoration(
        color: ArenaColors.navyBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: ArenaColors.gold, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: ArenaColors.gold.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  color: ArenaColors.gold,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: ArenaColors.goldLight,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        fairnessSubtitle,
                        style: const TextStyle(
                          color: ArenaColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: ArenaColors.success.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ArenaColors.success.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    state.isRngCryptographic ? 'CSPRNG' : 'TEST',
                    style: const TextStyle(
                      color: ArenaColors.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: ArenaColors.navySurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ArenaColors.gold.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    state.rngAlgorithmName,
                    style: const TextStyle(
                      color: ArenaColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'N = $total',
                    style: const TextStyle(
                      color: ArenaColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$distributionTitle (Expected 16.7% each)',
              style: const TextStyle(
                color: ArenaColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(6, (idx) {
                final face = idx + 1;
                final count = dist[face] ?? 0;
                final pct = total == 0 ? 0.0 : (count / total) * 100;
                final barRatio = total == 0 ? 0.08 : (count / maxCount).clamp(0.08, 1.0);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          total == 0 ? '0%' : '${pct.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: ArenaColors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 68,
                          alignment: Alignment.bottomCenter,
                          decoration: BoxDecoration(
                            color: ArenaColors.navySurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: FractionallySizedBox(
                            heightFactor: barRatio,
                            widthFactor: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: face == 6
                                      ? const [
                                          ArenaColors.goldLight,
                                          ArenaColors.gold,
                                        ]
                                      : [
                                          ArenaColors.gold.withValues(alpha: 0.78),
                                          ArenaColors.goldDark.withValues(alpha: 0.78),
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '$face ($count)',
                          style: const TextStyle(
                            color: ArenaColors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Text(
              recentRollsTitle,
              style: const TextStyle(
                color: ArenaColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 185,
              child: total == 0
                  ? Center(
                      child: Text(
                        noRollsYet,
                        style: const TextStyle(color: ArenaColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: state.diceHistory.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final record =
                            state.diceHistory[state.diceHistory.length - 1 - index];
                        final player = state.players[record.playerIndex];
                        final pColor = Color(player.color.primaryHex);

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: ArenaColors.navySurface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '#${record.rollNumber}',
                                style: const TextStyle(
                                  color: ArenaColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: pColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  player.name,
                                  style: const TextStyle(
                                    color: ArenaColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (record.wasTripleSixCancelled)
                                Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ArenaColors.danger
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    tripleSixCancelledLabel,
                                    style: const TextStyle(
                                      color: ArenaColors.danger,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: record.value == 6
                                      ? ArenaColors.gold
                                      : ArenaColors.navyElevated,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${record.value}',
                                  style: TextStyle(
                                    color: record.value == 6
                                        ? ArenaColors.navyDeep
                                        : ArenaColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
