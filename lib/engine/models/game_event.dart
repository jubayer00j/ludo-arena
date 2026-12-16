import 'game_move.dart';

/// Reason an extra roll was awarded to the active player.
enum ExtraTurnReason { rolledSix, capture, tokenFinished }

/// Structured domain events emitted by `LudoEngine` transitions.
///
/// The UI, Flame animations, audio, and future network sync listen to these
/// events without embedding rule logic in presentation code.
sealed class GameEvent {
  const GameEvent();
}

class DiceRolledEvent extends GameEvent {
  const DiceRolledEvent({
    required this.playerIndex,
    required this.value,
    required this.consecutiveSixes,
  });

  final int playerIndex;
  final int value;
  final int consecutiveSixes;
}

class TurnCancelledThreeSixesEvent extends GameEvent {
  const TurnCancelledThreeSixesEvent({required this.playerIndex});

  final int playerIndex;
}

class TurnSkippedNoMovesEvent extends GameEvent {
  const TurnSkippedNoMovesEvent({
    required this.playerIndex,
    required this.diceValue,
  });

  final int playerIndex;
  final int diceValue;
}

class TokenMovedEvent extends GameEvent {
  const TokenMovedEvent({required this.move});

  final GameMove move;
}

class TokenCapturedEvent extends GameEvent {
  const TokenCapturedEvent({
    required this.capturingPlayerIndex,
    required this.capturingTokenId,
    required this.capturedTokenIds,
    required this.trackIndex,
  });

  final int capturingPlayerIndex;
  final String capturingTokenId;
  final List<String> capturedTokenIds;
  final int trackIndex;
}

class TokenFinishedEvent extends GameEvent {
  const TokenFinishedEvent({
    required this.playerIndex,
    required this.tokenId,
    required this.finishedCount,
  });

  final int playerIndex;
  final String tokenId;
  final int finishedCount;
}

class ExtraTurnGrantedEvent extends GameEvent {
  const ExtraTurnGrantedEvent({
    required this.playerIndex,
    required this.reason,
  });

  final int playerIndex;
  final ExtraTurnReason reason;
}

class PlayerFinishedEvent extends GameEvent {
  const PlayerFinishedEvent({
    required this.playerIndex,
    required this.rank,
  });

  final int playerIndex;
  final int rank;
}

class GameOverEvent extends GameEvent {
  const GameOverEvent({
    required this.winnerIndex,
    required this.rankings,
    this.winningTeamId,
  });

  final int winnerIndex;
  final List<int> rankings;
  final int? winningTeamId;
}
