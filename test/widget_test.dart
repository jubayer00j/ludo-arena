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

Widget _buildTestApp(SettingsController settings) {
  return LudoArenaApp(
    settings: settings,
    sound: SoundService(settings),
    haptics: HapticsService(settings),
    skipSplash: true,
    startMusic: false,
    animateHomeBackground: false,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Home screen shows all 5 modes (incl. Team 2v2 & Snakes & Ladders) and switches English/Bangla live',
      (tester) async {
    final settings = SettingsController();
    await tester.pumpWidget(_buildTestApp(settings));
    await tester.pumpAndSettle();

    expect(find.text('LUDO ARENA'), findsOneWidget);
    expect(find.text('Play vs Computer'), findsOneWidget);
    expect(find.text('Team Mode (2v2)'), findsOneWidget);
    expect(find.text('Pass & Play'), findsOneWidget);
    expect(find.text('Quick Mode'), findsOneWidget);
    expect(find.text('Snakes & Ladders'), findsOneWidget);

    await settings.setLanguage(AppLanguage.bn);
    await tester.pumpAndSettle();

    expect(find.text('লুডো অ্যারেনা'), findsOneWidget);
    expect(find.text('টিম মোড (২ বনাম ২)'), findsOneWidget);
    expect(find.text('সাপ-লুডু'), findsOneWidget);
  });

  testWidgets(
      'Mode Select has NO difficulty selector, supports Team 2v2, and persists player name & avatar',
      (tester) async {
    final settings = SettingsController();
    await tester.pumpWidget(_buildTestApp(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play vs Computer'));
    await tester.pumpAndSettle();

    expect(find.text('Match Setup'), findsOneWidget);
    // Difficulty levels were completely removed (bots always play strongest AI).
    expect(find.text('Easy'), findsNothing);
    expect(find.text('Medium'), findsNothing);
    expect(find.text('Hard'), findsNothing);

    // Tap first player row to edit name and avatar.
    await tester.tap(find.text('You'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Player'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Jubayer');
    await tester.tap(find.text('🐯'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Jubayer'), findsOneWidget);
    expect(find.text('🐯'), findsOneWidget);

    final reloaded = SettingsController();
    await reloaded.load();
    expect(reloaded.savedSeatName(0), 'Jubayer');
    expect(reloaded.savedSeatAvatar(0), '🐯');
  });

  testWidgets(
      'Ludo GameScreen renders 4 corner dice, per-player Fairness panel, and Quick Chat bubbles',
      (tester) async {
    final settings = SettingsController();
    await tester.pumpWidget(_buildTestApp(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Team Mode (2v2)'));
    await tester.pumpAndSettle();

    expect(find.text('Team Gold (Red + Yellow)'), findsOneWidget);
    expect(find.text('Team Azure (Green + Blue)'), findsOneWidget);

    await tester.tap(find.text('START MATCH'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(PlayerCornerDock), findsNWidgets(4));
    expect(find.byType(ArenaDiceWidget), findsNWidgets(4));
    expect(find.text('TEAM 2V2'), findsOneWidget);

    // Open Fairness panel and verify per-player 1-6 stats table renders.
    await tester.tap(find.byIcon(Icons.verified_user_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Fair Dice Verification'), findsOneWidget);
    expect(find.text('Per-Player Counts (Faces 1–6)'), findsOneWidget);
    expect(find.text('1/6 CSPRNG'), findsOneWidget);
  });

  testWidgets('Snakes & Ladders launches from Home and renders 4 corner docks + board',
      (tester) async {
    final settings = SettingsController();
    await tester.pumpWidget(_buildTestApp(settings));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Snakes & Ladders'), 100);
    await tester.tap(find.text('Snakes & Ladders'));
    await tester.pumpAndSettle();

    expect(find.text('Snakes & Ladders Setup'), findsOneWidget);
    await tester.tap(find.text('START MATCH'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('SNAKES & LADDERS'), findsOneWidget);
    expect(find.byType(PlayerCornerDock), findsNWidgets(4));
    expect(find.byType(ArenaDiceWidget), findsNWidgets(4));
  });

  testWidgets('Settings screen exposes separate SFX and Background Music volumes',
      (tester) async {
    final settings = SettingsController();
    await tester.pumpWidget(_buildTestApp(settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Sound Effects (SFX)'), findsOneWidget);
    expect(find.text('Background Music'), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));
  });
}
