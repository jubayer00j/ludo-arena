import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/arena_theme.dart';

enum WinAction { playAgain, home, inspectFairness }

/// Victory celebration dialog presenting the champion, full podium standings,
/// per-player capture/sixes stats, and rematch/fairness controls.
class WinCelebrationDialog extends StatelessWidget {
  const WinCelebrationDialog({
    super.key,
    required this.state,
    required this.strings,
  });

  final GameState state;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final winner = state.winner ?? state.players.first;
    final winnerColor = Color(winner.color.primaryHex);

    return Dialog(
      backgroundColor: ArenaColors.navySurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: ArenaColors.gold, width: 2.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [ArenaColors.goldLight, ArenaColors.goldDark],
                ),
                boxShadow: [
                  BoxShadow(
                    color: ArenaColors.gold.withValues(alpha: 0.45),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: ArenaColors.navyDeep,
                size: 38,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              strings.victory,
              style: const TextStyle(
                color: ArenaColors.goldLight,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: winnerColor.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: winnerColor, width: 1.3),
              ),
              child: Text(
                strings.winnerBanner(winner.name),
                style: const TextStyle(
                  color: ArenaColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                strings.podiumRankings,
                style: const TextStyle(
                  color: ArenaColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(state.rankings.length, (rankIdx) {
              final pIdx = state.rankings[rankIdx];
              final player = state.players[pIdx];
              final stats = state.statsByPlayer[pIdx];
              final color = Color(player.color.primaryHex);
              final finished = state.finishedCountForPlayer(pIdx);

              return Container(
                margin: const EdgeInsets.only(bottom: 7),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: rankIdx == 0
                      ? ArenaColors.navyElevated
                      : ArenaColors.navyBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: rankIdx == 0
                        ? ArenaColors.gold.withValues(alpha: 0.7)
                        : ArenaColors.navyBorder.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '#${rankIdx + 1}',
                        style: TextStyle(
                          color: rankIdx == 0
                              ? ArenaColors.goldLight
                              : ArenaColors.textMuted,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ArenaColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      '$finished/${state.modeConfig.tokensToWin}  •  '
                      '${strings.capturesShort} ${stats.capturesMade}  •  '
                      '${strings.sixesShort} ${stats.sixesRolled}',
                      style: const TextStyle(
                        color: ArenaColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(WinAction.home),
                    child: Text(strings.home),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.of(context).pop(WinAction.playAgain),
                    child: Text(strings.playAgain),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(WinAction.inspectFairness),
              icon: const Icon(
                Icons.verified_user_rounded,
                size: 16,
                color: ArenaColors.gold,
              ),
              label: Text(
                strings.viewFairness,
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
