/// A single legal move computed by the Ludo engine for the active player.
class GameMove {
  const GameMove({
    required this.tokenId,
    required this.playerIndex,
    required this.tokenOwnerIndex,
    required this.fromProgress,
    required this.toProgress,
    required this.diceValue,
    required this.isEntryFromYard,
    required this.capturedTokenIds,
    required this.reachesHome,
    required this.landsOnSafeCell,
    required this.entersHomeColumn,
    required this.stepPath,
  });

  final String tokenId;

  /// Player executing this turn (may differ from [tokenOwnerIndex] in Team 2v2
  /// when a finished player controls their partner's remaining tokens).
  final int playerIndex;

  /// Seat that owns [tokenId].
  final int tokenOwnerIndex;

  final int fromProgress;
  final int toProgress;
  final int diceValue;
  final bool isEntryFromYard;
  final List<String> capturedTokenIds;
  final bool reachesHome;
  final bool landsOnSafeCell;
  final bool entersHomeColumn;

  /// Ordered progress checkpoints traversed during this move (for hop animation).
  final List<int> stepPath;

  bool get isCapture => capturedTokenIds.isNotEmpty;
  bool get isPartnerMove => playerIndex != tokenOwnerIndex;

  @override
  String toString() =>
      'GameMove($tokenId: $fromProgress->$toProgress, dice=$diceValue, '
      'captures=${capturedTokenIds.length}, home=$reachesHome, partner=$isPartnerMove)';
}
