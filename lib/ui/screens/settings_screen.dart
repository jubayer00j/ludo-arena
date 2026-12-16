import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../services/settings_service.dart';
import '../../theme/arena_theme.dart';

/// Settings screen with separate SFX and Music volume controls, vibration,
/// English/Bangla switcher, and cryptographic fairness explanation.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings.strings;

        return Scaffold(
          appBar: AppBar(title: Text(s.settings)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Card(
                child: Column(
                  children: [
                    _AudioSettingTile(
                      icon: Icons.volume_up_rounded,
                      title: s.soundEffects,
                      subtitle: s.soundEffectsDesc,
                      enabled: settings.soundEnabled,
                      volume: settings.sfxVolume,
                      onToggle: settings.setSoundEnabled,
                      onVolumeChanged: settings.setSfxVolume,
                    ),
                    const Divider(height: 1),
                    _AudioSettingTile(
                      icon: Icons.music_note_rounded,
                      title: s.backgroundMusic,
                      subtitle: s.backgroundMusicDesc,
                      enabled: settings.musicEnabled,
                      volume: settings.musicVolume,
                      onToggle: settings.setMusicEnabled,
                      onVolumeChanged: settings.setMusicVolume,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.vibration_rounded,
                        color: ArenaColors.gold,
                      ),
                      title: Text(
                        s.vibration,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ArenaColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        s.vibrationDesc,
                        style: const TextStyle(
                          color: ArenaColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      value: settings.vibrationEnabled,
                      onChanged: settings.setVibrationEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.translate_rounded,
                            color: ArenaColors.gold,
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.language,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: ArenaColors.textPrimary,
                                ),
                              ),
                              Text(
                                s.languageDesc,
                                style: const TextStyle(
                                  color: ArenaColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: AppLanguage.values.map((lang) {
                          final selected = settings.language == lang;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => settings.setLanguage(lang),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? ArenaColors.gold
                                        : ArenaColors.navyBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? ArenaColors.goldLight
                                          : ArenaColors.navyBorder,
                                    ),
                                  ),
                                  child: Text(
                                    lang.nativeLabel,
                                    style: TextStyle(
                                      color: selected
                                          ? ArenaColors.navyDeep
                                          : ArenaColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_user_rounded,
                            color: ArenaColors.gold,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.fairnessPromiseTitle,
                              style: const TextStyle(
                                color: ArenaColors.goldLight,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.fairnessPromiseBody,
                        style: const TextStyle(
                          color: ArenaColors.textMuted,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AudioSettingTile extends StatelessWidget {
  const _AudioSettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.volume,
    required this.onToggle,
    required this.onVolumeChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final double volume;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolumeChanged;

  @override
  Widget build(BuildContext context) {
    final pct = enabled ? (volume * 100).round() : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 6),
      child: Column(
        children: [
          SwitchListTile(
            secondary: Icon(icon, color: ArenaColors.gold),
            title: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: ArenaColors.textPrimary,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: const TextStyle(
                color: ArenaColors.textMuted,
                fontSize: 12,
              ),
            ),
            value: enabled,
            onChanged: onToggle,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 18, 4),
            child: Row(
              children: [
                Expanded(
                  child: Slider(
                    value: enabled ? volume : 0.0,
                    activeColor: ArenaColors.gold,
                    inactiveColor: ArenaColors.navyElevated,
                    onChanged: onVolumeChanged,
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: Text(
                    '$pct%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: ArenaColors.goldLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
