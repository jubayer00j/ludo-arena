import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/haptics_service.dart';
import 'services/settings_service.dart';
import 'services/sound_service.dart';
import 'theme/arena_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock portrait orientation for crisp one-handed mobile Ludo ergonomics.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ArenaColors.navyDeep,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final settings = SettingsController();
  await settings.load();
  final sound = SoundService(settings);
  final haptics = HapticsService(settings);

  runApp(
    LudoArenaApp(
      settings: settings,
      sound: sound,
      haptics: haptics,
    ),
  );
}
