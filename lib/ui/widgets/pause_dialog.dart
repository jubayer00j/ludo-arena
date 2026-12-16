import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../services/settings_service.dart';
import '../../theme/arena_theme.dart';

enum PauseAction { resume, restart, quit }

/// In-match pause modal allowing live adjustment of SFX & Music volumes,
/// vibration, language, restart, or returning to Home.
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_circle_filled_rounded,
                  color: ArenaColors.gold,
                  size: 40,
                ),
                const SizedBox(height: 6),
                Text(
                  s.paused,
                  style: const TextStyle(
                    color: ArenaColors.goldLight,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ArenaColors.navyBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _CompactVolumeControl(
                        icon: Icons.volume_up_rounded,
                        label: s.soundEffects,
                        enabled: settings.soundEnabled,
                        volume: settings.sfxVolume,
                        onToggle: settings.setSoundEnabled,
                        onVolumeChanged: settings.setSfxVolume,
                      ),
                      const Divider(height: 10),
                      _CompactVolumeControl(
                        icon: Icons.music_note_rounded,
                        label: s.backgroundMusic,
                        enabled: settings.musicEnabled,
                        volume: settings.musicVolume,
                        onToggle: settings.setMusicEnabled,
                        onVolumeChanged: settings.setMusicVolume,
                      ),
                      const Divider(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.vibration_rounded,
                                color: ArenaColors.gold,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                s.vibration,
                                style: const TextStyle(
                                  color: ArenaColors.textPrimary,
                                  fontSize: 13,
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
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.translate_rounded,
                                color: ArenaColors.gold,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                s.language,
                                style: const TextStyle(
                                  color: ArenaColors.textPrimary,
                                  fontSize: 13,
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
                                label:
                                    Text('EN', style: TextStyle(fontSize: 12)),
                              ),
                              ButtonSegment(
                                value: AppLanguage.bn,
                                label: Text(
                                  'বাংলা',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                            selected: {settings.language},
                            onSelectionChanged: (sel) =>
                                settings.setLanguage(sel.first),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(PauseAction.resume),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(s.resume),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(PauseAction.restart),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(s.restart),
                  ),
                ),
                const SizedBox(height: 6),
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

class _CompactVolumeControl extends StatelessWidget {
  const _CompactVolumeControl({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.volume,
    required this.onToggle,
    required this.onVolumeChanged,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final double volume;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolumeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, color: ArenaColors.gold, size: 19),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ArenaColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Switch(value: enabled, onChanged: onToggle),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: enabled ? volume : 0.0,
            activeColor: ArenaColors.gold,
            inactiveColor: ArenaColors.navyElevated,
            onChanged: onVolumeChanged,
          ),
        ),
      ],
    );
  }
}
