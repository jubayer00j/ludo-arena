import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../services/settings_service.dart';
import '../../theme/arena_theme.dart';

enum PauseAction { resume, restart, quit }

/// In-match pause modal allowing instant toggle of sound/vibration/language,
/// restart, or returning to Home without losing match progress.
class PauseDialog extends StatelessWidget {
  const PauseDialog({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings.strings;
        return Dialog(
          backgroundColor: ArenaColors.navySurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: ArenaColors.gold, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_circle_filled_rounded,
                  color: ArenaColors.gold,
                  size: 42,
                ),
                const SizedBox(height: 8),
                Text(
                  s.paused,
                  style: const TextStyle(
                    color: ArenaColors.goldLight,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                // Quick inline settings toggles.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ArenaColors.navyBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.volume_up_rounded,
                                color: ArenaColors.gold,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                s.soundEffects,
                                style: const TextStyle(
                                  color: ArenaColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: settings.soundEnabled,
                            onChanged: settings.setSoundEnabled,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.vibration_rounded,
                                color: ArenaColors.gold,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                s.vibration,
                                style: const TextStyle(
                                  color: ArenaColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: settings.vibrationEnabled,
                            onChanged: settings.setVibrationEnabled,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.translate_rounded,
                                color: ArenaColors.gold,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                s.language,
                                style: const TextStyle(
                                  color: ArenaColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          SegmentedButton<AppLanguage>(
                            showSelectedIcon: false,
                            style: ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              backgroundColor:
                                  WidgetStateProperty.resolveWith((states) {
                                return states.contains(WidgetState.selected)
                                    ? ArenaColors.gold
                                    : ArenaColors.navySurface;
                              }),
                              foregroundColor:
                                  WidgetStateProperty.resolveWith((states) {
                                return states.contains(WidgetState.selected)
                                    ? ArenaColors.navyDeep
                                    : ArenaColors.textPrimary;
                              }),
                            ),
                            segments: const [
                              ButtonSegment(
                                value: AppLanguage.en,
                                label: Text('EN', style: TextStyle(fontSize: 12)),
                              ),
                              ButtonSegment(
                                value: AppLanguage.bn,
                                label: Text('বাংলা', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                            selected: {settings.language},
                            onSelectionChanged: (sel) =>
                                settings.setLanguage(sel.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(PauseAction.resume),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(s.resume),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(PauseAction.restart),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(s.restart),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(PauseAction.quit),
                  icon: const Icon(
                    Icons.exit_to_app_rounded,
                    color: ArenaColors.textMuted,
                    size: 18,
                  ),
                  label: Text(
                    s.quitHome,
                    style: const TextStyle(color: ArenaColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
