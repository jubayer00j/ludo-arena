import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';

/// Persisted user preferences for sound, vibration, and language (English/Bangla).
class SettingsController extends ChangeNotifier {
  SettingsController({
    bool soundEnabled = true,
    bool vibrationEnabled = true,
    AppLanguage language = AppLanguage.en,
  })  : _soundEnabled = soundEnabled,
        _vibrationEnabled = vibrationEnabled,
        _language = language;

  static const _kSoundKey = 'ludo_arena_sound';
  static const _kVibrationKey = 'ludo_arena_vibration';
  static const _kLanguageKey = 'ludo_arena_language';

  bool _soundEnabled;
  bool _vibrationEnabled;
  AppLanguage _language;

  bool get soundEnabled => _soundEnabled;
  bool get vibrationEnabled => _vibrationEnabled;
  AppLanguage get language => _language;
  AppStrings get strings => AppStrings.of(_language);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_kSoundKey) ?? true;
      _vibrationEnabled = prefs.getBool(_kVibrationKey) ?? true;
      _language = AppLanguage.fromCode(prefs.getString(_kLanguageKey));
      notifyListeners();
    } catch (_) {
      // Fall back silently to defaults if storage is unavailable in tests.
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    if (_soundEnabled == value) return;
    _soundEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSoundKey, value);
    } catch (_) {}
  }

  Future<void> setVibrationEnabled(bool value) async {
    if (_vibrationEnabled == value) return;
    _vibrationEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kVibrationKey, value);
    } catch (_) {}
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLanguageKey, lang.code);
    } catch (_) {}
  }
}
