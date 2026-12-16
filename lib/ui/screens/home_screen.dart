import 'package:material_ui/material_ui.dart';

import '../../services/haptics_service.dart';
import '../../services/settings_service.dart';
import '../../services/sound_service.dart';
import '../../theme/arena_theme.dart';
import '../widgets/arena_background.dart';
import '../widgets/arena_route.dart';
import 'mode_select_screen.dart';
import 'settings_screen.dart';
import '../../l10n/app_strings.dart';

/// Entry presets passed from Home cards to ModeSelectScreen.
enum ModePreset { vsBots, team2v2, passAndPlay, quickMode, snakesAndLadders }

/// Premium navy & gold Home Screen with animated starlight backdrop, glossy
/// metallic mode cards, zero ads, and smooth page transitions.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.sound,
    required this.haptics,
    this.animateBackground = true,
  });

  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;
  final bool animateBackground;

  void _openModeSelect(BuildContext context, ModePreset preset) {
    haptics.tap();
    sound.playTap();
    Navigator.of(context).push(
      ArenaPageRoute<void>(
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
      ArenaPageRoute<void>(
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
          body: ArenaBackground(
            animated: animateBackground,
            child: SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      child: Column(
                        children: [
                          // Top Utility Bar: Language toggle + Settings.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  haptics.tap();
                                  sound.playTap();
                                  final next =
                                      settings.language == AppLanguage.en
                                          ? AppLanguage.bn
                                          : AppLanguage.en;
                                  settings.setLanguage(next);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF1B3B66),
                                        ArenaColors.navySurface,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: ArenaColors.gold
                                          .withValues(alpha: 0.45),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x55040A14),
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.translate_rounded,
                                        size: 16,
                                        color: ArenaColors.goldLight,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        settings.language == AppLanguage.en
                                            ? 'EN / বাংলা'
                                            : 'বাংলা / EN',
                                        style: const TextStyle(
                                          color: ArenaColors.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _openSettings(context),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFF1E4170),
                                        ArenaColors.navySurface,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: ArenaColors.gold
                                          .withValues(alpha: 0.45),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x55040A14),
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.settings_rounded,
                                    color: ArenaColors.goldLight,
                                    size: 21,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Hero Logo Crest with metallic gold ring & warm glow.
                          Container(
                            width: 108,
                            height: 108,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  ArenaColors.goldLight,
                                  ArenaColors.gold,
                                  ArenaColors.goldDark,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: ArenaColors.gold
                                      .withValues(alpha: 0.30),
                                  blurRadius: 28,
                                  spreadRadius: 2,
                                ),
                                const BoxShadow(
                                  color: Color(0x99030812),
                                  blurRadius: 14,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(25),
                              child: Image.asset(
                                'assets/logo.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFFFF0BE),
                                ArenaColors.gold,
                                Color(0xFFC59634),
                              ],
                            ).createShader(bounds),
                            child: Text(
                              s.appTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 3.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.tagline,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ArenaColors.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Primary Hero CTA: Play vs Computer.
                          _PremiumModeCard(
                            icon: Icons.smart_toy_rounded,
                            accent: ArenaColors.gold,
                            title: s.vsBotsTitle,
                            subtitle: s.vsBotsSubtitle,
                            isPrimary: true,
                            onTap: () =>
                                _openModeSelect(context, ModePreset.vsBots),
                          ),
                          const SizedBox(height: 10),

                          // 2-column compact row: Team 2v2 + Pass & Play.
                          Row(
                            children: [
                              Expanded(
                                child: _CompactModeTile(
                                  icon: Icons.shield_rounded,
                                  accent: ArenaColors.yellow,
                                  title: s.teamModeTitle,
                                  subtitle: s.team2v2Desc,
                                  onTap: () => _openModeSelect(
                                    context,
                                    ModePreset.team2v2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _CompactModeTile(
                                  icon: Icons.groups_rounded,
                                  accent: ArenaColors.blue,
                                  title: s.passAndPlayTitle,
                                  subtitle: s.passAndPlaySubtitle,
                                  onTap: () => _openModeSelect(
                                    context,
                                    ModePreset.passAndPlay,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Quick Mode card.
                          _PremiumModeCard(
                            icon: Icons.bolt_rounded,
                            accent: ArenaColors.green,
                            title: s.quickModeTitle,
                            subtitle: s.quickModeSubtitle,
                            onTap: () =>
                                _openModeSelect(context, ModePreset.quickMode),
                          ),
                          const SizedBox(height: 10),

                          // Snakes & Ladders Mode card.
                          _PremiumModeCard(
                            icon: Icons.stairs_rounded,
                            accent: const Color(0xFFFF8C42),
                            title: s.snakesLaddersTitle,
                            subtitle: s.snakesLaddersSubtitle,
                            badgeText: '10×10',
                            onTap: () => _openModeSelect(
                              context,
                              ModePreset.snakesAndLadders,
                            ),
                          ),

                          const Spacer(),
                          const SizedBox(height: 14),

                          // Fairness & Offline Trust Strip.
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  ArenaColors.navySurface.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ArenaColors.gold.withValues(alpha: 0.25),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PremiumModeCard extends StatelessWidget {
  const _PremiumModeCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isPrimary = false,
    this.badgeText,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isPrimary;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: isPrimary
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFBE6A4),
                      ArenaColors.gold,
                      Color(0xFFC09333),
                    ],
                  )
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF204578),
                      ArenaColors.navySurface,
                    ],
                  ),
            border: Border.all(
              color: isPrimary
                  ? const Color(0xFFFFF3CC)
                  : ArenaColors.gold.withValues(alpha: 0.32),
              width: isPrimary ? 1.6 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: isPrimary
                    ? ArenaColors.gold.withValues(alpha: 0.28)
                    : const Color(0x66040A14),
                blurRadius: isPrimary ? 16 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isPrimary
                      ? ArenaColors.navyDeep.withValues(alpha: 0.14)
                      : accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isPrimary
                        ? ArenaColors.navyDeep.withValues(alpha: 0.18)
                        : accent.withValues(alpha: 0.50),
                  ),
                ),
                child: Icon(
                  icon,
                  color: isPrimary ? ArenaColors.navyDeep : accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isPrimary
                                  ? ArenaColors.navyDeep
                                  : ArenaColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (badgeText != null) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Text(
                              badgeText!,
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isPrimary
                            ? ArenaColors.navyDeep.withValues(alpha: 0.80)
                            : ArenaColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: isPrimary ? ArenaColors.navyDeep : ArenaColors.gold,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactModeTile extends StatelessWidget {
  const _CompactModeTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF204578),
                ArenaColors.navySurface,
              ],
            ),
            border: Border.all(
              color: ArenaColors.gold.withValues(alpha: 0.32),
              width: 1.1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66040A14),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: accent.withValues(alpha: 0.50)),
                ),
                child: Icon(icon, color: accent, size: 21),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ArenaColors.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ArenaColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
