import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../l10n/app_strings.dart';
import '../../services/haptics_service.dart';
import '../../services/settings_service.dart';
import '../../services/sound_service.dart';
import '../../theme/arena_theme.dart';
import 'mode_select_screen.dart';
import 'settings_screen.dart';

/// Clean, premium navy & gold Home Screen with zero ads or clutter.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.sound,
    required this.haptics,
  });

  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;

  void _openModeSelect(BuildContext context, ModePreset preset) {
    haptics.tap();
    sound.playTap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModeSelectScreen(
          preset: preset,
          settings: settings,
          sound: sound,
          haptics: haptics,
        ),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    haptics.tap();
    sound.playTap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(settings: settings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings.strings;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  ArenaColors.navyDeep,
                  ArenaColors.navyBg,
                  Color(0xFF0A192E),
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Column(
                  children: [
                    // Top Utility Row: Language toggle + Settings.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            haptics.tap();
                            final next = settings.language == AppLanguage.en
                                ? AppLanguage.bn
                                : AppLanguage.en;
                            settings.setLanguage(next);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: ArenaColors.navySurface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: ArenaColors.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.translate_rounded,
                                  size: 16,
                                  color: ArenaColors.gold,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  settings.language == AppLanguage.en
                                      ? 'EN / বাংলা'
                                      : 'বাংলা / EN',
                                  style: const TextStyle(
                                    color: ArenaColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _openSettings(context),
                          tooltip: s.settings,
                          style: IconButton.styleFrom(
                            backgroundColor: ArenaColors.navySurface,
                            side: BorderSide(
                              color: ArenaColors.gold.withValues(alpha: 0.35),
                            ),
                          ),
                          icon: const Icon(
                            Icons.settings_rounded,
                            color: ArenaColors.gold,
                          ),
                        ),
                      ],
                    ),

                    const Spacer(flex: 2),

                    // Hero Logo Crest & Brand Wordmark.
                    Container(
                      width: 126,
                      height: 126,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: ArenaColors.gold.withValues(alpha: 0.5),
                          width: 1.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: ArenaColors.gold.withValues(alpha: 0.22),
                            blurRadius: 28,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Image.asset(
                          'assets/logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      s.appTitle,
                      style: const TextStyle(
                        color: ArenaColors.gold,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.tagline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ArenaColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),

                    const Spacer(flex: 2),

                    // Mode Cards.
                    _ModeCard(
                      icon: Icons.smart_toy_rounded,
                      accent: ArenaColors.gold,
                      title: s.vsBotsTitle,
                      subtitle: s.vsBotsSubtitle,
                      isPrimary: true,
                      onTap: () => _openModeSelect(context, ModePreset.vsBots),
                    ),
                    const SizedBox(height: 12),
                    _ModeCard(
                      icon: Icons.groups_rounded,
                      accent: ArenaColors.blue,
                      title: s.passAndPlayTitle,
                      subtitle: s.passAndPlaySubtitle,
                      onTap: () =>
                          _openModeSelect(context, ModePreset.passAndPlay),
                    ),
                    const SizedBox(height: 12),
                    _ModeCard(
                      icon: Icons.bolt_rounded,
                      accent: ArenaColors.green,
                      title: s.quickModeTitle,
                      subtitle: s.quickModeSubtitle,
                      onTap: () =>
                          _openModeSelect(context, ModePreset.quickMode),
                    ),

                    const Spacer(flex: 2),

                    // Fairness & Offline Trust Strip.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: ArenaColors.navySurface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: ArenaColors.gold.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_user_rounded,
                            color: ArenaColors.gold,
                            size: 15,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              s.offlineFairFooter,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ArenaColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: isPrimary
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ArenaColors.goldLight,
                      ArenaColors.gold,
                      ArenaColors.goldDark,
                    ],
                  )
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ArenaColors.navyElevated,
                      ArenaColors.navySurface,
                    ],
                  ),
            border: Border.all(
              color: isPrimary
                  ? ArenaColors.goldLight
                  : ArenaColors.gold.withValues(alpha: 0.28),
              width: isPrimary ? 1.5 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isPrimary
                      ? ArenaColors.navyDeep.withValues(alpha: 0.14)
                      : accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: isPrimary ? ArenaColors.navyDeep : accent,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isPrimary
                            ? ArenaColors.navyDeep
                            : ArenaColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: isPrimary
                            ? ArenaColors.navyDeep.withValues(alpha: 0.78)
                            : ArenaColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: isPrimary ? ArenaColors.navyDeep : ArenaColors.gold,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Entry presets passed from Home cards to ModeSelectScreen.
enum ModePreset { vsBots, passAndPlay, quickMode }

/// Helper extension to map a `PlayerType` bot difficulty nicely.
extension BotDifficultyHelper on PlayerType {
  String label(AppStrings s) {
    return switch (this) {
      PlayerType.human => s.human,
      PlayerType.botEasy => '${s.bot} • ${s.easy}',
      PlayerType.botMedium => '${s.bot} • ${s.medium}',
      PlayerType.botHard => '${s.bot} • ${s.hard}',
    };
  }
}
