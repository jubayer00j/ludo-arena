import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../services/settings_service.dart';
import '../../theme/arena_theme.dart';

/// Settings screen for sound, vibration, language (English / Bangla), and
/// cryptographic fairness verification details.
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
          appBar: AppBar(
            title: Text(s.settings),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.volume_up_rounded,
                        color: ArenaColors.gold,
                      ),
                      title: Text(
                        s.soundEffects,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ArenaColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        s.soundEffectsDesc,
                        style: const TextStyle(
                          color: ArenaColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      value: settings.soundEnabled,
                      onChanged: settings.setSoundEnabled,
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
                              padding: const EdgeInsets.symmetric(horizontal: 4),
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
