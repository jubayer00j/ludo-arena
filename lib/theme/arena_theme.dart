import 'package:material_ui/material_ui.dart';

/// Premium navy + gold visual design system derived directly from `assets/logo.png`.
class ArenaColors {
  const ArenaColors._();

  static const Color navyBg = Color(0xFF0C1F38);
  static const Color navyDeep = Color(0xFF071426);
  static const Color navySurface = Color(0xFF132C4E);
  static const Color navyElevated = Color(0xFF1C3B66);
  static const Color navyBorder = Color(0xFF284B7A);

  static const Color gold = Color(0xFFE9C468);
  static const Color goldLight = Color(0xFFF6DC92);
  static const Color goldDark = Color(0xFFB5913D);

  static const Color ivory = Color(0xFFF7F2E7);
  static const Color boardTrackCell = Color(0xFFF5EFE1);
  static const Color boardGridLine = Color(0xFFCBD4E0);
  static const Color textPrimary = Color(0xFFF6F2E9);
  static const Color textMuted = Color(0xFF9EB3CE);

  static const Color red = Color(0xFFE11513);
  static const Color green = Color(0xFF25A536);
  static const Color yellow = Color(0xFFFDCC04);
  static const Color blue = Color(0xFF0170BA);

  static const Color danger = Color(0xFFE55353);
  static const Color success = Color(0xFF34C759);
}

class ArenaTheme {
  const ArenaTheme._();

  static ThemeData build() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: ArenaColors.gold,
      brightness: Brightness.dark,
      primary: ArenaColors.gold,
      onPrimary: ArenaColors.navyDeep,
      secondary: ArenaColors.goldLight,
      onSecondary: ArenaColors.navyDeep,
      surface: ArenaColors.navySurface,
      onSurface: ArenaColors.textPrimary,
      error: ArenaColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ArenaColors.navyBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: ArenaColors.navyBg,
        foregroundColor: ArenaColors.textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: ArenaColors.gold,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      cardTheme: CardThemeData(
        color: ArenaColors.navySurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: ArenaColors.gold.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ArenaColors.gold,
          foregroundColor: ArenaColors.navyDeep,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ArenaColors.gold,
          side: const BorderSide(color: ArenaColors.gold, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: ArenaColors.gold.withValues(alpha: 0.16),
        thickness: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ArenaColors.navyDeep;
          }
          return ArenaColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ArenaColors.gold;
          }
          return ArenaColors.navyElevated;
        }),
      ),
    );
  }
}
