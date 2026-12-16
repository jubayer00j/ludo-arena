import 'package:material_ui/material_ui.dart';

import 'services/haptics_service.dart';
import 'services/settings_service.dart';
import 'services/sound_service.dart';
import 'theme/arena_theme.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/splash_screen.dart';

/// Root widget for Ludo Arena managing theme, settings, audio, and splash->home transition.
class LudoArenaApp extends StatefulWidget {
  const LudoArenaApp({
    super.key,
    required this.settings,
    required this.sound,
    required this.haptics,
    this.skipSplash = false,
  });

  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;
  final bool skipSplash;

  @override
  State<LudoArenaApp> createState() => _LudoArenaAppState();
}

class _LudoArenaAppState extends State<LudoArenaApp> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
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
                ),
        );
      },
    );
  }
}
