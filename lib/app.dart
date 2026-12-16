import 'package:material_ui/material_ui.dart';

import 'services/haptics_service.dart';
import 'services/settings_service.dart';
import 'services/sound_service.dart';
import 'theme/arena_theme.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/splash_screen.dart';

/// Root widget for Ludo Arena managing theme, settings, audio lifecycle,
/// background music loop, and splash-to-home transition.
class LudoArenaApp extends StatefulWidget {
  const LudoArenaApp({
    super.key,
    required this.settings,
    required this.sound,
    required this.haptics,
    this.skipSplash = false,
    this.startMusic = true,
    this.animateHomeBackground = true,
  });

  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;
  final bool skipSplash;
  final bool startMusic;
  final bool animateHomeBackground;

  @override
  State<LudoArenaApp> createState() => _LudoArenaAppState();
}

class _LudoArenaAppState extends State<LudoArenaApp>
    with WidgetsBindingObserver {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _showSplash = !widget.skipSplash;
    if (widget.startMusic) {
      widget.sound.syncBackgroundMusic();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.startMusic) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      widget.sound.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      widget.sound.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Ludo Arena',
          debugShowCheckedModeBanner: false,
          theme: ArenaTheme.build(),
          home: _showSplash
              ? SplashScreen(
                  settings: widget.settings,
                  onFinished: () {
                    if (mounted) {
                      setState(() => _showSplash = false);
                    }
                  },
                )
              : HomeScreen(
                  settings: widget.settings,
                  sound: widget.sound,
                  haptics: widget.haptics,
                  animateBackground: widget.animateHomeBackground,
                ),
        );
      },
    );
  }
}
