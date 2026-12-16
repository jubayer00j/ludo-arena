import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/arena_theme.dart';

/// Quick Chat & Funny Emoji reaction picker shown during gameplay.
class QuickChatSheet extends StatelessWidget {
  const QuickChatSheet({
    super.key,
    required this.sender,
    required this.strings,
    required this.onSelected,
  });

  final PlayerConfig sender;
  final AppStrings strings;
  final void Function(String message) onSelected;

  @override
  Widget build(BuildContext context) {
    final senderColor = Color(sender.color.primaryHex);

    return Container(
      decoration: const BoxDecoration(
        color: ArenaColors.navyBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: ArenaColors.gold, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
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
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: senderColor,
                      border: Border.all(color: ArenaColors.gold, width: 1.4),
                    ),
                    child:
                        Text(sender.avatar, style: const TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.chatTitle,
                          style: const TextStyle(
                            color: ArenaColors.goldLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          sender.name,
                          style: const TextStyle(
                            color: ArenaColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                strings.quickPhrases.toUpperCase(),
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: strings.chatPhrases.map((phrase) {
                  return ActionChip(
                    backgroundColor: ArenaColors.navySurface,
                    side: BorderSide(
                      color: ArenaColors.gold.withValues(alpha: 0.35),
                    ),
                    label: Text(
                      phrase,
                      style: const TextStyle(
                        color: ArenaColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      onSelected(phrase);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                strings.emojisTitle.toUpperCase(),
                style: const TextStyle(
                  color: ArenaColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppStrings.chatEmojis.map((emoji) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.of(context).pop();
                      onSelected(emoji);
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: ArenaColors.navySurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: ArenaColors.gold.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
