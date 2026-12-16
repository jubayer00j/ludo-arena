import 'dart:math' as math;

/// Abstraction for dice generation so live gameplay uses a cryptographic CSPRNG
/// while unit tests can inject deterministic sequences.
abstract class DiceRng {
  /// Returns an integer uniformly distributed in `1..6`.
  int nextRoll();

  /// Human-readable label shown in the Fairness verification panel.
  String get algorithmName;

  /// Whether this RNG is cryptographically secure.
  bool get isCryptographic;
}

/// Cryptographically secure, unbiased 6-sided die backed by `Random.secure()`.
///
/// On Android, `Random.secure()` reads directly from the OS CSPRNG (`/dev/urandom`
/// / BoringSSL), with zero rubber-banding, zero bot rigging, and zero hidden state.
class FairDiceRng implements DiceRng {
  FairDiceRng() : _secure = math.Random.secure();

  final math.Random _secure;

  @override
  int nextRoll() => _secure.nextInt(6) + 1;

  @override
  String get algorithmName => 'OS CSPRNG (Random.secure)';

  @override
  bool get isCryptographic => true;
}

/// Deterministic dice RNG for automated tests and replay verification.
class ScriptedDiceRng implements DiceRng {
  ScriptedDiceRng(List<int> rolls, {this.fallbackSeed = 42})
      : _rolls = List<int>.from(rolls),
        _fallback = math.Random(fallbackSeed);

  final List<int> _rolls;
  final int fallbackSeed;
  final math.Random _fallback;
  int _cursor = 0;

  @override
  int nextRoll() {
    if (_cursor < _rolls.length) {
      final value = _rolls[_cursor++];
      if (value < 1 || value > 6) {
        throw RangeError.range(value, 1, 6, 'scripted roll');
      }
      return value;
    }
    return _fallback.nextInt(6) + 1;
  }

  @override
  String get algorithmName => 'Deterministic Scripted RNG';

  @override
  bool get isCryptographic => false;
}

/// Audit record of a single dice roll for the Fairness History panel.
class DiceRollRecord {
  const DiceRollRecord({
    required this.rollNumber,
    required this.turnNumber,
    required this.playerIndex,
    required this.slotIndex,
    required this.value,
    required this.timestamp,
    this.wasTripleSixCancelled = false,
  });

  final int rollNumber;
  final int turnNumber;
  final int playerIndex;
  final int slotIndex;
  final int value;
  final DateTime timestamp;
  final bool wasTripleSixCancelled;
}
