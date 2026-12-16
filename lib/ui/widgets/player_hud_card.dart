import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';

/// Compact HUD card displaying a player's color crest, name, AI/Human tag,
/// home progress pips, and active turn highlight.
class PlayerHudCard extends StatelessWidget {
  const PlayerHudCard({
    super.key,
    required this.player,
    required this.isActive,
    required this.finishedTokens,
    required this.tokensToWin,
    required this.captures,
    required this.typeBadge,
  });

  final PlayerConfig player;
  final bool isActive;
  final int finishedTokens;
  final int tokensToWin;
  final int captures;
  final String typeBadge;

  @override
  Widget build(BuildContext context) {
    final color = Color(player.color.primaryHex);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? ArenaColors.navyElevated : ArenaColors.navySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? ArenaColors.gold
              : color.withValues(alpha: 0.40),
          width: isActive ? 2.0 : 1.0,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: ArenaColors.gold.withValues(alpha: 0.24),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          // Jewel crest badge.
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.3, -0.3),
                colors: [
                  Color(player.color.lightHex),
                  color,
                  Color(player.color.darkHex),
                ],
              ),
              border: Border.all(
                color: isActive ? ArenaColors.goldLight : ArenaColors.goldDark,
                width: 1.8,
              ),
            ),
            child: Icon(
              player.isBot ? Icons.smart_toy_rounded : Icons.person_rounded,
              size: 15,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isActive
                              ? ArenaColors.goldLight
                              : ArenaColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      typeBadge,
                      style: const TextStyle(
                        color: ArenaColors.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    ...List.generate(tokensToWin, (i) {
                      final done = i < finishedTokens;
                      return Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? ArenaColors.gold : ArenaColors.navyDeep,
                          border: Border.all(
                            color: done
                                ? ArenaColors.goldLight
                                : color.withValues(alpha: 0.7),
                            width: 1.2,
                          ),
                        ),
                      );
                    }),
                    if (captures > 0) ...[
                      const Spacer(),
                      Icon(
                        Icons.bolt_rounded,
                        size: 12,
                        color: ArenaColors.gold.withValues(alpha: 0.85),
                      ),
                      Text(
                        '$captures',
                        style: const TextStyle(
                          color: ArenaColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
