import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/models/player.dart';
import '../l10n/app_strings.dart';

/// Persisted user preferences for SFX/music volumes, vibration, language,
/// and saved player seat names & avatars across sessions.
class SettingsController extends ChangeNotifier {
  SettingsController({
    bool soundEnabled = true,
    double sfxVolume = 0.85,
    bool musicEnabled = true,
    double musicVolume = 0.35,
    bool vibrationEnabled = true,
    AppLanguage language = AppLanguage.en,
  })  : _soundEnabled = soundEnabled,
        _sfxVolume = sfxVolume,
        _musicEnabled = musicEnabled,
        _musicVolume = musicVolume,
        _vibrationEnabled = vibrationEnabled,
        _language = language;

  static const _kSoundKey = 'ludo_arena_sound';
  static const _kSfxVolKey = 'ludo_arena_sfx_vol';
  static const _kMusicKey = 'ludo_arena_music';
  static const _kMusicVolKey = 'ludo_arena_music_vol';
  static const _kVibrationKey = 'ludo_arena_vibration';
  static const _kLanguageKey = 'ludo_arena_language';

  static String _seatNameKey(int seat) => 'ludo_arena_seat_${seat}_name';
  static String _seatAvatarKey(int seat) => 'ludo_arena_seat_${seat}_avatar';

  bool _soundEnabled;
  double _sfxVolume;
  bool _musicEnabled;
  double _musicVolume;
  bool _vibrationEnabled;
  AppLanguage _language;

  final Map<int, String> _savedNames = {};
  final Map<int, String> _savedAvatars = {};

  bool get soundEnabled => _soundEnabled;
  double get sfxVolume => _sfxVolume;
  double get effectiveSfxVolume => _soundEnabled ? _sfxVolume : 0.0;

  bool get musicEnabled => _musicEnabled;
  double get musicVolume => _musicVolume;
  double get effectiveMusicVolume => _musicEnabled ? _musicVolume : 0.0;

  bool get vibrationEnabled => _vibrationEnabled;
  AppLanguage get language => _language;
  AppStrings get strings => AppStrings.of(_language);

  String? savedSeatName(int seatIndex) => _savedNames[seatIndex];
  String savedSeatAvatar(int seatIndex, {bool isBot = false}) =>
      _savedAvatars[seatIndex] ?? ArenaAvatars.forSeat(seatIndex, isBot: isBot);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_kSoundKey) ?? true;
      _sfxVolume = (prefs.getDouble(_kSfxVolKey) ?? 0.85).clamp(0.0, 1.0);
      _musicEnabled = prefs.getBool(_kMusicKey) ?? true;
      _musicVolume = (prefs.getDouble(_kMusicVolKey) ?? 0.35).clamp(0.0, 1.0);
      _vibrationEnabled = prefs.getBool(_kVibrationKey) ?? true;
      _language = AppLanguage.fromCode(prefs.getString(_kLanguageKey));

      for (var i = 0; i < 6; i++) {
        final name = prefs.getString(_seatNameKey(i));
        if (name != null && name.trim().isNotEmpty) {
          _savedNames[i] = name.trim();
        }
        final avatar = prefs.getString(_seatAvatarKey(i));
        if (avatar != null && avatar.isNotEmpty) {
          _savedAvatars[i] = avatar;
        }
      }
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

  Future<void> setSfxVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    if ((_sfxVolume - clamped).abs() < 0.005) return;
    _sfxVolume = clamped;
    if (clamped > 0 && !_soundEnabled) {
      _soundEnabled = true;
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kSfxVolKey, clamped);
      await prefs.setBool(_kSoundKey, _soundEnabled);
    } catch (_) {}
  }

  Future<void> setMusicEnabled(bool value) async {
    if (_musicEnabled == value) return;
    _musicEnabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMusicKey, value);
    } catch (_) {}
  }

  Future<void> setMusicVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    if ((_musicVolume - clamped).abs() < 0.005) return;
    _musicVolume = clamped;
    if (clamped > 0 && !_musicEnabled) {
      _musicEnabled = true;
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kMusicVolKey, clamped);
      await prefs.setBool(_kMusicKey, _musicEnabled);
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

  Future<void> saveSeatProfile(
    int seatIndex, {
    required String name,
    required String avatar,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) {
      _savedNames[seatIndex] = trimmed;
    }
    if (avatar.isNotEmpty) {
      _savedAvatars[seatIndex] = avatar;
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (trimmed.isNotEmpty) {
        await prefs.setString(_seatNameKey(seatIndex), trimmed);
      }
      if (avatar.isNotEmpty) {
        await prefs.setString(_seatAvatarKey(seatIndex), avatar);
      }
    } catch (_) {}
  }
}
