import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/arena_theme.dart';

/// Shared Fairness Verification sheet for both Ludo and Snakes & Ladders.
///
/// Displays OS CSPRNG status, overall 1–6 distribution histogram, a complete
/// per-player 1–6 face count matrix (so players can verify neither humans nor
/// bots receive rigged rolls), and chronological roll history.
class DiceHistorySheet extends StatelessWidget {
  const DiceHistorySheet({
    super.key,
    required this.players,
    required this.diceHistory,
    required this.diceDistribution,
    required this.perPlayerDistribution,
    required this.rngAlgorithmName,
    required this.isRngCryptographic,
    required this.strings,
  });

  factory DiceHistorySheet.fromLudo({
    Key? key,
    required GameState state,
    required AppStrings strings,
  }) =>
      DiceHistorySheet(
        key: key,
        players: state.players,
        diceHistory: state.diceHistory,
        diceDistribution: state.diceDistribution,
        perPlayerDistribution: state.perPlayerDiceDistribution,
        rngAlgorithmName: state.rngAlgorithmName,
        isRngCryptographic: state.isRngCryptographic,
        strings: strings,
      );

  factory DiceHistorySheet.fromSnakes({
    Key? key,
    required SnakesLaddersState state,
    required AppStrings strings,
  }) =>
      DiceHistorySheet(
        key: key,
        players: state.players,
        diceHistory: state.diceHistory,
        diceDistribution: state.diceDistribution,
        perPlayerDistribution: state.perPlayerDiceDistribution,
        rngAlgorithmName: state.rngAlgorithmName,
        isRngCryptographic: state.isRngCryptographic,
        strings: strings,
      );

  final List<PlayerConfig> players;
  final List<DiceRollRecord> diceHistory;
  final Map<int, int> diceDistribution;
  final Map<int, Map<int, int>> perPlayerDistribution;
  final String rngAlgorithmName;
  final bool isRngCryptographic;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final total = diceHistory.length;
    final maxCount =
        diceDistribution.values.fold<int>(1, (a, b) => a > b ? a : b);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: const BoxDecoration(
        color: ArenaColors.navyBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: ArenaColors.gold, width: 1.8),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
              const SizedBox(height: 12),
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
                          strings.fairnessTitle,
                          style: const TextStyle(
                            color: ArenaColors.goldLight,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          strings.fairnessSubtitle,
                          style: const TextStyle(
                            color: ArenaColors.textMuted,
                            fontSize: 11.5,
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
                      isRngCryptographic ? '1/6 CSPRNG' : 'TEST RNG',
                      style: const TextStyle(
                        color: ArenaColors.success,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: ArenaColors.navySurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ArenaColors.gold.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        rngAlgorithmName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ArenaColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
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

              const SizedBox(height: 14),
              Text(
                '${strings.distributionTitle} (Expected 16.7% each)',
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(6, (idx) {
                  final face = idx + 1;
                  final count = diceDistribution[face] ?? 0;
                  final pct = total == 0 ? 0.0 : (count / total) * 100;
                  final barRatio = total == 0
                      ? 0.08
                      : (count / maxCount).clamp(0.08, 1.0);

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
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
                            height: 58,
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
                                            ArenaColors.gold
                                                .withValues(alpha: 0.78),
                                            ArenaColors.goldDark
                                                .withValues(alpha: 0.78),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$face ($count)',
                            style: const TextStyle(
                              color: ArenaColors.textPrimary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),

              // Per-Player 1–6 Face Count Breakdown Matrix!
              const SizedBox(height: 16),
              Text(
                strings.perPlayerStatsTitle,
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ArenaColors.navySurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: ArenaColors.gold.withValues(alpha: 0.22),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          flex: 4,
                          child: Text(
                            '',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        for (var f = 1; f <= 6; f++)
                          Expanded(
                            child: Text(
                              '$f',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: f == 6
                                    ? ArenaColors.goldLight
                                    : ArenaColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        const SizedBox(
                          width: 30,
                          child: Text(
                            'Σ',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: ArenaColors.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 10),
                    ...List.generate(players.length, (pIdx) {
                      final player = players[pIdx];
                      final counts = perPlayerDistribution[pIdx] ?? const {};
                      final pTotal =
                          counts.values.fold<int>(0, (a, b) => a + b);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(player.color.primaryHex),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    player.avatar,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      player.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: ArenaColors.textPrimary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            for (var f = 1; f <= 6; f++)
                              Expanded(
                                child: Text(
                                  '${counts[f] ?? 0}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: f == 6
                                        ? ArenaColors.goldLight
                                        : ArenaColors.textPrimary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            SizedBox(
                              width: 30,
                              child: Text(
                                '$pTotal',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  color: ArenaColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 14),
              Text(
                strings.recentRollsTitle,
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: total == 0
                    ? Center(
                        child: Text(
                          strings.noRollsYet,
                          style: const TextStyle(color: ArenaColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: diceHistory.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 5),
                        itemBuilder: (context, index) {
                          final record =
                              diceHistory[diceHistory.length - 1 - index];
                          final player = players[record.playerIndex];
                          final pColor = Color(player.color.primaryHex);

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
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
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: pColor,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${player.avatar} ${player.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: ArenaColors.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (record.wasTripleSixCancelled)
                                  Container(
                                    margin: const EdgeInsets.only(right: 6),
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
                                      strings.tripleSixTag,
                                      style: const TextStyle(
                                        color: ArenaColors.danger,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: record.value == 6
                                        ? ArenaColors.gold
                                        : ArenaColors.navyElevated,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Text(
                                    '${record.value}',
                                    style: TextStyle(
                                      color: record.value == 6
                                          ? ArenaColors.navyDeep
                                          : ArenaColors.textPrimary,
                                      fontSize: 13.5,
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
      ),
    );
  }
}
