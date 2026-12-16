import 'settings_service.dart';

/// Audio effects controller interface (wired to offline WAV SFX in Phase 4).
class SoundService {
  SoundService(this._settings);

  final SettingsController _settings;

  bool get isEnabled => _settings.soundEnabled;

  Future<void> playTap() async {}
  Future<void> playDiceRoll() async {}
  Future<void> playTokenHop() async {}
  Future<void> playCapture() async {}
  Future<void> playHomeReached() async {}
  Future<void> playTripleSixBuzz() async {}
  Future<void> playVictory() async {}

  Future<void> dispose() async {}
}
