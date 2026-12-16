import 'package:audioplayers/audioplayers.dart';

import 'settings_service.dart';

/// Offline game audio controller managing a low-latency SFX pool AND a
/// seamless looping ambient background music track with independent volume
/// controls persisted in [SettingsController].
class SoundService {
  SoundService(this._settings) {
    _settings.addListener(_onSettingsChanged);
  }

  final SettingsController _settings;
  final List<AudioPlayer> _sfxPool = [];
  AudioPlayer? _musicPlayer;
  int _cursor = 0;
  bool _musicStarted = false;
  bool _lifecyclePaused = false;

  static const _poolSize = 3;

  bool get isSfxEnabled => _settings.effectiveSfxVolume > 0.005;
  bool get isMusicEnabled => _settings.effectiveMusicVolume > 0.005;

  AudioPlayer _nextSfxPlayer() {
    if (_sfxPool.length < _poolSize) {
      final player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _sfxPool.add(player);
      return player;
    }
    final player = _sfxPool[_cursor % _sfxPool.length];
    _cursor = (_cursor + 1) % _sfxPool.length;
    return player;
  }

  Future<void> _playSfx(String assetPath, {double gain = 1.0}) async {
    final vol = (_settings.effectiveSfxVolume * gain).clamp(0.0, 1.0);
    if (vol <= 0.005) return;
    try {
      final player = _nextSfxPlayer();
      await player.play(
        AssetSource(assetPath),
        volume: vol,
        mode: PlayerMode.lowLatency,
      );
    } catch (_) {
      // Headless unit/widget tests do not have native audio channels.
    }
  }

  /// Starts or syncs the ambient background music loop with current settings.
  Future<void> syncBackgroundMusic() async {
    if (_lifecyclePaused) return;
    final vol = _settings.effectiveMusicVolume;
    try {
      if (vol <= 0.005) {
        if (_musicStarted && _musicPlayer != null) {
          await _musicPlayer!.pause();
        }
        return;
      }
      _musicPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.loop);
      if (!_musicStarted) {
        _musicStarted = true;
        await _musicPlayer!.play(
          AssetSource('sfx/bg_music.wav'),
          volume: vol,
        );
      } else {
        await _musicPlayer!.setVolume(vol);
        if (_musicPlayer!.state != PlayerState.playing) {
          await _musicPlayer!.resume();
        }
      }
    } catch (_) {
      // Ignore in headless tests.
    }
  }

  Future<void> onAppPaused() async {
    _lifecyclePaused = true;
    try {
      await _musicPlayer?.pause();
    } catch (_) {}
  }

  Future<void> onAppResumed() async {
    _lifecyclePaused = false;
    await syncBackgroundMusic();
  }

  void _onSettingsChanged() {
    syncBackgroundMusic();
  }

  Future<void> playTap() => _playSfx('sfx/tap.wav', gain: 0.65);
  Future<void> playDiceRoll() => _playSfx('sfx/dice_roll.wav', gain: 0.95);
  Future<void> playTokenHop() => _playSfx('sfx/token_hop.wav', gain: 0.80);
  Future<void> playCapture() => _playSfx('sfx/capture.wav', gain: 1.0);
  Future<void> playHomeReached() => _playSfx('sfx/home_reached.wav', gain: 0.95);
  Future<void> playTripleSixBuzz() => _playSfx('sfx/triple_six.wav', gain: 0.90);
  Future<void> playVictory() => _playSfx('sfx/victory.wav', gain: 1.0);
  Future<void> playChatPop() => _playSfx('sfx/chat_pop.wav', gain: 0.72);

  Future<void> dispose() async {
    _settings.removeListener(_onSettingsChanged);
    for (final p in _sfxPool) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _sfxPool.clear();
    try {
      await _musicPlayer?.dispose();
    } catch (_) {}
    _musicPlayer = null;
  }
}
