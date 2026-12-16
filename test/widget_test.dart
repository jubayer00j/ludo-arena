import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_arena/app.dart';
import 'package:ludo_arena/l10n/app_strings.dart';
import 'package:ludo_arena/services/haptics_service.dart';
import 'package:ludo_arena/services/settings_service.dart';
import 'package:ludo_arena/services/sound_service.dart';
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
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LUDO ARENA'), findsOneWidget);
    expect(find.text('Play vs AI Bots'), findsOneWidget);
    expect(find.text('Pass & Play'), findsOneWidget);
    expect(find.text('Quick Mode'), findsOneWidget);

    // Switch language to Bangla via SettingsController.
    await settings.setLanguage(AppLanguage.bn);
    await tester.pumpAndSettle();

    expect(find.text('লুডো অ্যারেনা'), findsOneWidget);
    expect(find.text('বটদের সাথে খেলুন'), findsOneWidget);
    expect(find.text('পাস অ্যান্ড প্লে'), findsOneWidget);
    expect(find.text('কুইক মোড'), findsOneWidget);
  });

  testWidgets('Opening Play vs AI Bots navigates to Mode Select screen',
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
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play vs AI Bots'));
    await tester.pumpAndSettle();

    expect(find.text('Match Setup'), findsOneWidget);
    expect(find.text('START MATCH'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
  });
}
