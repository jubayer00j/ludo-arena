import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_arena/app.dart';
import 'package:ludo_arena/l10n/app_strings.dart';
import 'package:ludo_arena/services/haptics_service.dart';
import 'package:ludo_arena/services/settings_service.dart';
import 'package:ludo_arena/services/sound_service.dart';
import 'package:ludo_arena/ui/widgets/dice_widget.dart';
import 'package:ludo_arena/ui/widgets/player_corner_dock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home screen displays all modes and switches English/Bangla live',
      (tester) async {
    final settings = SettingsController();
    final sound = SoundService(settings);
    final haptics = HapticsService(settings);

    await tester.pumpWidget(
      LudoArenaApp(
        settings: settings,
        sound: sound,
        haptics: haptics,
        skipSplash: true,
        startMusic: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LUDO ARENA'), findsOneWidget);
    expect(find.text('Play vs AI Bots'), findsOneWidget);
    expect(find.text('Pass & Play'), findsOneWidget);
    expect(find.text('Quick Mode'), findsOneWidget);

    await settings.setLanguage(AppLanguage.bn);
    await tester.pumpAndSettle();

    expect(find.text('লুডো অ্যারেনা'), findsOneWidget);
    expect(find.text('বটদের সাথে খেলুন'), findsOneWidget);
    expect(find.text('পাস অ্যান্ড প্লে'), findsOneWidget);
    expect(find.text('কুইক মোড'), findsOneWidget);
  });

  testWidgets(
      'Mode Select edits player name & avatar and persists across sessions',
      (tester) async {
    final settings = SettingsController();
    final sound = SoundService(settings);
    final haptics = HapticsService(settings);

    await tester.pumpWidget(
      LudoArenaApp(
        settings: settings,
        sound: sound,
        haptics: haptics,
        skipSplash: true,
        startMusic: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play vs AI Bots'));
    await tester.pumpAndSettle();

    expect(find.text('Match Setup'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);

    // Tap first player row to edit name and avatar.
    await tester.tap(find.text('You'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Player'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Jubayer');
    await tester.tap(find.text('🐉'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Jubayer'), findsOneWidget);
    expect(find.text('🐉'), findsOneWidget);

    // Verify persistence by loading a brand new SettingsController.
    final reloaded = SettingsController();
    await reloaded.load();
    expect(reloaded.savedSeatName(0), 'Jubayer');
    expect(reloaded.savedSeatAvatar(0), '🐉');
  });

  testWidgets(
      'GameScreen renders 4 per-player corner dice, turn banner, and Quick Chat bubbles',
      (tester) async {
    final settings = SettingsController();
    final sound = SoundService(settings);
    final haptics = HapticsService(settings);

    await tester.pumpWidget(
      LudoArenaApp(
        settings: settings,
        sound: sound,
        haptics: haptics,
        skipSplash: true,
        startMusic: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play vs AI Bots'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('START MATCH'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // 4 corner player docks, each with its own dedicated dice widget (no universal dice).
    expect(find.byType(PlayerCornerDock), findsNWidgets(4));
    expect(find.byType(ArenaDiceWidget), findsNWidgets(4));
    expect(find.text('Your turn — Tap your dice'), findsOneWidget);

    // Open in-game Quick Chat sheet & send a phrase -> pops speech bubble!
    await tester.tap(find.byIcon(Icons.chat_bubble_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Good luck!'), findsOneWidget);
    expect(find.text('Nice move!'), findsOneWidget);
    expect(find.text('Oh no!'), findsOneWidget);
    expect(find.text('Hurry up!'), findsOneWidget);

    await tester.tap(find.text('Good luck!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Speech bubble appears on the game screen.
    expect(find.text('Good luck!'), findsOneWidget);
  });

  testWidgets('Settings screen exposes separate SFX and Background Music volumes',
      (tester) async {
    final settings = SettingsController();
    final sound = SoundService(settings);
    final haptics = HapticsService(settings);

    await tester.pumpWidget(
      LudoArenaApp(
        settings: settings,
        sound: sound,
        haptics: haptics,
        skipSplash: true,
        startMusic: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Sound Effects (SFX)'), findsOneWidget);
    expect(find.text('Background Music'), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));

    await settings.setMusicVolume(0.5);
    await settings.setSfxVolume(0.7);

    final reloaded = SettingsController();
    await reloaded.load();
    expect(reloaded.musicVolume, closeTo(0.5, 0.01));
    expect(reloaded.sfxVolume, closeTo(0.7, 0.01));
  });
}
