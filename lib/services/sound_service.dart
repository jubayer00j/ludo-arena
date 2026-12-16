import 'package:audioplayers/audioplayers.dart';

import 'settings_service.dart';

/// Offline low-latency sound effects service backed by compact synthesized WAVs.
///
/// Uses a small round-robin pool of `AudioPlayer` instances so rapid token hops
/// play cleanly without cutting off captures or chimes, while keeping memory
/// usage minimal on 2GB RAM Android devices.
class SoundService {
  SoundService(this._settings);

  final SettingsController _settings;
  final List<AudioPlayer> _pool = [];
  int _cursor = 0;

  static const _poolSize = 3;

  bool get isEnabled => _settings.soundEnabled;

  AudioPlayer _nextPlayer() {
    if (_pool.length < _poolSize) {
      final player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(player);
      return player;
    }
    final player = _pool[_cursor % _pool.length];
    _cursor = (_cursor + 1) % _pool.length;
    return player;
  }

  Future<void> _play(String assetPath, {double volume = 0.85}) async {
    if (!isEnabled) return;
    try {
      final player = _nextPlayer();
      await player.play(
        AssetSource(assetPath),
        volume: volume,
        mode: PlayerMode.lowLatency,
      );
    } catch (_) {
      // Audio playback is optional in headless unit/widget test environments.
    }
  }

  Future<void> playTap() => _play('sfx/tap.wav', volume: 0.55);
  Future<void> playDiceRoll() => _play('sfx/dice_roll.wav', volume: 0.85);
  Future<void> playTokenHop() => _play('sfx/token_hop.wav', volume: 0.70);
  Future<void> playCapture() => _play('sfx/capture.wav', volume: 0.92);
  Future<void> playHomeReached() => _play('sfx/home_reached.wav', volume: 0.90);
  Future<void> playTripleSixBuzz() => _play('sfx/triple_six.wav', volume: 0.85);
  Future<void> playVictory() => _play('sfx/victory.wav', volume: 0.95);

  Future<void> dispose() async {
    for (final p in _pool) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _pool.clear();
  }
}
