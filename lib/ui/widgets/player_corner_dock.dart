import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';
import 'dice_widget.dart';

/// Corner player pod placed beside each board corner, pairing Avatar, Name,
/// optional Team / Square badge, progress pips (for Ludo), dedicated per-player
/// Dice, and animated speech bubble.
class PlayerCornerDock extends StatelessWidget {
  const PlayerCornerDock({
    super.key,
    required this.player,
    required this.alignRight,
    required this.isTopRow,
    required this.isActive,
    required this.canRoll,
    required this.isRolling,
    required this.diceValue,
    required this.consecutiveSixes,
    required this.finishedTokens,
    required this.tokensToWin,
    required this.onRoll,
    this.chatBubbleText,
    this.badgeLabel,
    this.customSubtitle,
  });

  final PlayerConfig player;
  final bool alignRight;
  final bool isTopRow;
  final bool isActive;
  final bool canRoll;
  final bool isRolling;
  final int diceValue;
  final int consecutiveSixes;
  final int finishedTokens;
  final int tokensToWin;
  final VoidCallback onRoll;
  final String? chatBubbleText;

  /// Optional pill next to player name (e.g. `T1` / `T2` in Team 2v2).
  final String? badgeLabel;

  /// Optional replacement for token progress dots (e.g. `Sq 42` in Snakes & Ladders).
  final String? customSubtitle;

  @override
  Widget build(BuildContext context) {
    final color = Color(player.color.primaryHex);
    final light = Color(player.color.lightHex);
    final dark = Color(player.color.darkHex);

    final avatarSection = Expanded(
      child: Row(
        mainAxisAlignment:
            alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!alignRight)
            _AvatarBadge(
              avatar: player.avatar,
              color: color,
              light: light,
              dark: dark,
              isActive: isActive,
              isBot: player.isBot,
            ),
          if (!alignRight) const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (alignRight && badgeLabel != null) ...[
                      _MiniTag(label: badgeLabel!, color: color),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isActive
                              ? ArenaColors.goldLight
                              : ArenaColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (!alignRight && badgeLabel != null) ...[
                      const SizedBox(width: 4),
                      _MiniTag(label: badgeLabel!, color: color),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                if (customSubtitle != null)
                  Text(
                    customSubtitle!,
                    style: TextStyle(
                      color: isActive
                          ? ArenaColors.gold
                          : ArenaColors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(tokensToWin, (i) {
                      final done = i < finishedTokens;
                      return Container(
                        width: 8,
                        height: 8,
                        margin: EdgeInsets.only(
                          right: alignRight ? 0 : 3,
                          left: alignRight ? 3 : 0,
                        ),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? ArenaColors.gold : ArenaColors.navyDeep,
                          border: Border.all(
                            color: done
                                ? ArenaColors.goldLight
                                : color.withValues(alpha: 0.8),
                            width: 1.1,
                          ),
                        ),
                      );
                    }),
                  ),
              ],
            ),
          ),
          if (alignRight) const SizedBox(width: 6),
          if (alignRight)
            _AvatarBadge(
              avatar: player.avatar,
              color: color,
              light: light,
              dark: dark,
              isActive: isActive,
              isBot: player.isBot,
            ),
        ],
      ),
    );

    final diceSection = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ArenaDiceWidget(
          value: diceValue,
          accentColor: color,
          isActiveTurn: isActive,
          canRoll: canRoll,
          isRolling: isRolling,
          onRoll: onRoll,
          size: 46,
        ),
        if (isActive && consecutiveSixes > 0) ...[
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final filled = i < consecutiveSixes;
              return Container(
                width: 5.5,
                height: 5.5,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? (consecutiveSixes >= 2
                          ? ArenaColors.danger
                          : ArenaColors.goldLight)
                      : ArenaColors.navyDeep,
                ),
              );
            }),
          ),
        ],
      ],
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isActive
                  ? [
                      const Color(0xFF214678),
                      color.withValues(alpha: 0.36),
                    ]
                  : [
                      ArenaColors.navySurface.withValues(alpha: 0.94),
                      ArenaColors.navyDeep.withValues(alpha: 0.94),
                    ],
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isActive
                  ? ArenaColors.goldLight
                  : color.withValues(alpha: 0.55),
              width: isActive ? 2.1 : 1.1,
            ),
            boxShadow: [
              if (isActive)
                BoxShadow(
                  color: ArenaColors.gold.withValues(alpha: 0.34),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              const BoxShadow(
                color: Color(0x66040A14),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: alignRight
                ? [diceSection, const SizedBox(width: 8), avatarSection]
                : [avatarSection, const SizedBox(width: 8), diceSection],
          ),
        ),
        if (chatBubbleText != null)
          Positioned(
            top: isTopRow ? -30 : -34,
            left: alignRight ? null : 4,
            right: alignRight ? 4 : null,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(chatBubbleText),
              tween: Tween(begin: 0.65, end: 1.0),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 145),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: ArenaColors.ivory,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ArenaColors.gold, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66040A14),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  chatBubbleText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ArenaColors.navyDeep,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: ArenaColors.gold.withValues(alpha: 0.7), width: 0.8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: ArenaColors.goldLight,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge({
    required this.avatar,
    required this.color,
    required this.light,
    required this.dark,
    required this.isActive,
    required this.isBot,
  });

  final String avatar;
  final Color color;
  final Color light;
  final Color dark;
  final bool isActive;
  final bool isBot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.3),
              colors: [light, color, dark],
            ),
            border: Border.all(
              color: isActive ? ArenaColors.goldLight : ArenaColors.goldDark,
              width: isActive ? 2.0 : 1.4,
            ),
          ),
          child: Text(avatar, style: const TextStyle(fontSize: 17)),
        ),
        if (isBot)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: ArenaColors.navyDeep,
                shape: BoxShape.circle,
                border: Border.all(color: ArenaColors.gold, width: 0.9),
              ),
              child: const Icon(
                Icons.memory_rounded,
                size: 8,
                color: ArenaColors.goldLight,
              ),
            ),
          ),
      ],
    );
  }
}
