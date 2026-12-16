import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/arena_theme.dart';

enum WinAction { playAgain, home, inspectFairness }

/// Visual Winner Podium screen/modal presenting 1st/2nd/3rd podium pillars
/// with avatars, full standings stats, Rematch button, and Fairness log link.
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: ArenaColors.gold, width: 2.0),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: ArenaColors.goldLight,
              size: 44,
            ),
            const SizedBox(height: 6),
            Text(
              strings.victory,
              style: const TextStyle(
                color: ArenaColors.goldLight,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: winnerColor.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: winnerColor, width: 1.3),
              ),
              child: Text(
                '${winner.avatar}  ${strings.winnerBanner(winner.name)}',
                style: const TextStyle(
                  color: ArenaColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Visual 2nd - 1st - 3rd Podium Pillars!
            _PodiumRow(state: state),

            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                strings.podiumRankings.toUpperCase(),
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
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
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                      child: Text(
                        player.avatar,
                        style: const TextStyle(fontSize: 12),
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
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '$finished/${state.modeConfig.tokensToWin} • '
                      '${strings.capturesShort} ${stats.capturesMade} • '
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
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(WinAction.playAgain),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: Text(strings.rematch),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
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

class _PodiumRow extends StatelessWidget {
  const _PodiumRow({required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final rankings = state.rankings;
    if (rankings.isEmpty) return const SizedBox.shrink();

    final first = state.players[rankings[0]];
    final second = rankings.length > 1 ? state.players[rankings[1]] : null;
    final third = rankings.length > 2 ? state.players[rankings[2]] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (second != null)
          Expanded(
            child: _PodiumPillar(
              player: second,
              rank: 2,
              height: 54,
              medalColor: const Color(0xFFC0C9D6),
            ),
          ),
        if (second != null) const SizedBox(width: 8),
        Expanded(
          child: _PodiumPillar(
            player: first,
            rank: 1,
            height: 76,
            medalColor: ArenaColors.gold,
          ),
        ),
        if (third != null) const SizedBox(width: 8),
        if (third != null)
          Expanded(
            child: _PodiumPillar(
              player: third,
              rank: 3,
              height: 40,
              medalColor: const Color(0xFFCD7F32),
            ),
          ),
      ],
    );
  }
}

class _PodiumPillar extends StatelessWidget {
  const _PodiumPillar({
    required this.player,
    required this.rank,
    required this.height,
    required this.medalColor,
  });

  final PlayerConfig player;
  final int rank;
  final double height;
  final Color medalColor;

  @override
  Widget build(BuildContext context) {
    final color = Color(player.color.primaryHex);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: rank == 1 ? 46 : 38,
          height: rank == 1 ? 46 : 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: medalColor, width: 2.2),
            boxShadow: rank == 1
                ? [
                    BoxShadow(
                      color: ArenaColors.gold.withValues(alpha: 0.4),
                      blurRadius: 12,
                    ),
                  ]
                : const [],
          ),
          child: Text(
            player.avatar,
            style: TextStyle(fontSize: rank == 1 ? 22 : 18),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          player.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: ArenaColors.textPrimary,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: height,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                medalColor.withValues(alpha: 0.35),
                ArenaColors.navyBg,
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: Border.all(color: medalColor.withValues(alpha: 0.8)),
          ),
          child: Text(
            '#$rank',
            style: TextStyle(
              color: medalColor,
              fontSize: rank == 1 ? 22 : 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
