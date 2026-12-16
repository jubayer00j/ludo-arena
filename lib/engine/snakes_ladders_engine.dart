import 'models/board_config.dart';
import 'models/dice.dart';
import 'models/player.dart';

/// Data-driven 10x10 Snakes & Ladders board definition.
class SnakesLaddersBoardConfig {
  const SnakesLaddersBoardConfig({
    this.gridSize = 10,
    this.winningSquare = 100,
    required this.ladders,
    required this.snakes,
  });

  final int gridSize;
  final int winningSquare;

  /// Map of ladder base square -> ladder top square (bottom < top).
  final Map<int, int> ladders;

  /// Map of snake head square -> snake tail square (head > tail).
  final Map<int, int> snakes;

  /// Classic well-balanced 10x10 Snakes & Ladders layout with 8 ladders & 8 snakes.
  static const standard = SnakesLaddersBoardConfig(
    ladders: {
      4: 25,
      13: 46,
      33: 49,
      42: 63,
      50: 69,
      62: 81,
      74: 92,
      85: 97,
    },
    snakes: {
      27: 5,
      40: 3,
      43: 18,
      54: 31,
      66: 45,
      76: 58,
      89: 53,
      99: 41,
    },
  );

  /// Converts square `1..100` into `(col, row)` in boustrophedon order
  /// (1 at bottom-left `(0, 9)`, 10 at bottom-right `(9, 9)`, 11 at `(9, 8)`,
  /// ..., 100 at top-left `(0, 0)`). Square `0` rests on square `1`'s corner.
  GridCoord coordForSquare(int square) {
    if (square <= 0) {
      return const GridCoord(0.0, 9.0);
    }
    final clamped = square.clamp(1, winningSquare);
    final zeroIdx = clamped - 1;
    final rowFromBottom = zeroIdx ~/ gridSize;
    final colInRow = zeroIdx % gridSize;
    final col = rowFromBottom.isEven ? colInRow : (gridSize - 1 - colInRow);
    final row = gridSize - 1 - rowFromBottom;
    return GridCoord(col.toDouble(), row.toDouble());
  }

  /// Reverse mapping from integer grid cell `(col, row)` to square number `1..100`.
  int squareAtCell(int col, int row) {
    final rowFromBottom = gridSize - 1 - row;
    final colInRow = rowFromBottom.isEven ? col : (gridSize - 1 - col);
    return rowFromBottom * gridSize + colInRow + 1;
  }
}

/// Structured outcome of a single Snakes & Ladders dice roll & move.
class SnakesRollOutcome {
  const SnakesRollOutcome({
    required this.playerIndex,
    required this.diceValue,
    required this.fromSquare,
    required this.landedSquare,
    required this.finalSquare,
    required this.stepPath,
    required this.climbedLadder,
    required this.bittenBySnake,
    required this.overshotHundred,
    required this.tripleSixCancelled,
    required this.extraTurnGranted,
    required this.wonMatch,
  });

  final int playerIndex;
  final int diceValue;
  final int fromSquare;
  final int landedSquare;
  final int finalSquare;
  final List<int> stepPath;
  final bool climbedLadder;
  final bool bittenBySnake;
  final bool overshotHundred;
  final bool tripleSixCancelled;
  final bool extraTurnGranted;
  final bool wonMatch;
}

/// Immutable state snapshot for a Snakes & Ladders match.
class SnakesLaddersState {
  const SnakesLaddersState({
    required this.board,
    required this.players,
    required this.positions,
    required this.activePlayerIndex,
    required this.lastDiceValue,
    required this.consecutiveSixes,
    required this.turnNumber,
    required this.diceHistory,
    required this.laddersClimbed,
    required this.snakesHit,
    required this.rankings,
    required this.isGameOver,
    required this.rngAlgorithmName,
    required this.isRngCryptographic,
    this.lastOutcome,
  });

  final SnakesLaddersBoardConfig board;
  final List<PlayerConfig> players;

  /// Current board square `0..100` for each player (`0` = before square 1).
  final List<int> positions;
  final int activePlayerIndex;
  final int? lastDiceValue;
  final int consecutiveSixes;
  final int turnNumber;
  final List<DiceRollRecord> diceHistory;
  final List<int> laddersClimbed;
  final List<int> snakesHit;
  final List<int> rankings;
  final bool isGameOver;
  final String rngAlgorithmName;
  final bool isRngCryptographic;
  final SnakesRollOutcome? lastOutcome;

  PlayerConfig get activePlayer => players[activePlayerIndex];
  int? get winnerIndex => rankings.isNotEmpty ? rankings.first : null;
  PlayerConfig? get winner =>
      winnerIndex != null ? players[winnerIndex!] : null;

  Map<int, int> get diceDistribution {
    final dist = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};
    for (final r in diceHistory) {
      dist[r.value] = (dist[r.value] ?? 0) + 1;
    }
    return dist;
  }

  Map<int, Map<int, int>> get perPlayerDiceDistribution {
    final result = <int, Map<int, int>>{
      for (var i = 0; i < players.length; i++)
        i: <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0},
    };
    for (final r in diceHistory) {
      final bucket = result[r.playerIndex];
      if (bucket != null) {
        bucket[r.value] = (bucket[r.value] ?? 0) + 1;
      }
    }
    return result;
  }
}

/// Pure Dart Snakes & Ladders rules engine backed by cryptographically fair RNG.
class SnakesLaddersEngine {
  SnakesLaddersEngine({DiceRng? rng, DateTime Function()? clock})
      : _rng = rng ?? FairDiceRng(),
        _clock = clock ?? DateTime.now;

  final DiceRng _rng;
  final DateTime Function() _clock;

  SnakesLaddersState createInitialState({
    required List<PlayerConfig> players,
    SnakesLaddersBoardConfig board = SnakesLaddersBoardConfig.standard,
  }) {
    if (players.length < 2 || players.length > 4) {
      throw RangeError.range(players.length, 2, 4, 'players.length');
    }
    return SnakesLaddersState(
      board: board,
      players: List<PlayerConfig>.unmodifiable(players),
      positions: List<int>.unmodifiable(List<int>.filled(players.length, 0)),
      activePlayerIndex: 0,
      lastDiceValue: null,
      consecutiveSixes: 0,
      turnNumber: 1,
      diceHistory: const [],
      laddersClimbed:
          List<int>.unmodifiable(List<int>.filled(players.length, 0)),
      snakesHit: List<int>.unmodifiable(List<int>.filled(players.length, 0)),
      rankings: const [],
      isGameOver: false,
      rngAlgorithmName: _rng.algorithmName,
      isRngCryptographic: _rng.isCryptographic,
    );
  }

  /// Rolls the fair die, applies exact-100 movement, resolves ladders/snakes,
  /// and advances the turn.
  SnakesLaddersState rollAndMove(SnakesLaddersState state) {
    if (state.isGameOver) {
      throw StateError('Cannot roll after Snakes & Ladders match has ended.');
    }

    final roll = _rng.nextRoll();
    if (roll < 1 || roll > 6) {
      throw StateError('DiceRng returned invalid face: $roll');
    }

    final pIdx = state.activePlayerIndex;
    final player = state.players[pIdx];
    final nextSixes = roll == 6 ? state.consecutiveSixes + 1 : 0;
    final tripleSixCancelled = roll == 6 && nextSixes >= 3;

    final record = DiceRollRecord(
      rollNumber: state.diceHistory.length + 1,
      turnNumber: state.turnNumber,
      playerIndex: pIdx,
      slotIndex: player.slotIndex,
      value: roll,
      timestamp: _clock(),
      wasTripleSixCancelled: tripleSixCancelled,
    );
    final updatedHistory = List<DiceRollRecord>.unmodifiable([
      ...state.diceHistory,
      record,
    ]);

    final fromSquare = state.positions[pIdx];

    if (tripleSixCancelled) {
      final outcome = SnakesRollOutcome(
        playerIndex: pIdx,
        diceValue: roll,
        fromSquare: fromSquare,
        landedSquare: fromSquare,
        finalSquare: fromSquare,
        stepPath: const [],
        climbedLadder: false,
        bittenBySnake: false,
        overshotHundred: false,
        tripleSixCancelled: true,
        extraTurnGranted: false,
        wonMatch: false,
      );
      return SnakesLaddersState(
        board: state.board,
        players: state.players,
        positions: state.positions,
        activePlayerIndex: (pIdx + 1) % state.players.length,
        lastDiceValue: roll,
        consecutiveSixes: 0,
        turnNumber: state.turnNumber + 1,
        diceHistory: updatedHistory,
        laddersClimbed: state.laddersClimbed,
        snakesHit: state.snakesHit,
        rankings: state.rankings,
        isGameOver: false,
        rngAlgorithmName: state.rngAlgorithmName,
        isRngCryptographic: state.isRngCryptographic,
        lastOutcome: outcome,
      );
    }

    final target = fromSquare + roll;
    if (target > state.board.winningSquare) {
      // Exact roll required to reach 100!
      final outcome = SnakesRollOutcome(
        playerIndex: pIdx,
        diceValue: roll,
        fromSquare: fromSquare,
        landedSquare: fromSquare,
        finalSquare: fromSquare,
        stepPath: const [],
        climbedLadder: false,
        bittenBySnake: false,
        overshotHundred: true,
        tripleSixCancelled: false,
        extraTurnGranted: false,
        wonMatch: false,
      );
      return SnakesLaddersState(
        board: state.board,
        players: state.players,
        positions: state.positions,
        activePlayerIndex: (pIdx + 1) % state.players.length,
        lastDiceValue: roll,
        consecutiveSixes: 0,
        turnNumber: state.turnNumber + 1,
        diceHistory: updatedHistory,
        laddersClimbed: state.laddersClimbed,
        snakesHit: state.snakesHit,
        rankings: state.rankings,
        isGameOver: false,
        rngAlgorithmName: state.rngAlgorithmName,
        isRngCryptographic: state.isRngCryptographic,
        lastOutcome: outcome,
      );
    }

    final stepPath = [for (var s = fromSquare + 1; s <= target; s++) s];
    final ladderTop = state.board.ladders[target];
    final snakeTail = state.board.snakes[target];
    final climbedLadder = ladderTop != null;
    final bittenBySnake = snakeTail != null;
    final finalSquare = ladderTop ?? snakeTail ?? target;

    final updatedPositions = List<int>.from(state.positions)
      ..[pIdx] = finalSquare;
    final updatedLadders = List<int>.from(state.laddersClimbed);
    final updatedSnakes = List<int>.from(state.snakesHit);
    if (climbedLadder) updatedLadders[pIdx]++;
    if (bittenBySnake) updatedSnakes[pIdx]++;

    final won = finalSquare == state.board.winningSquare;
    final extraTurn = !won && roll == 6;

    final rankings = won
        ? List<int>.unmodifiable(
            [
              pIdx,
              ...[
                for (var i = 0; i < state.players.length; i++)
                  if (i != pIdx) i,
              ]..sort((a, b) {
                  final posCmp =
                      updatedPositions[b].compareTo(updatedPositions[a]);
                  if (posCmp != 0) return posCmp;
                  return a.compareTo(b);
                }),
            ],
          )
        : const <int>[];

    final outcome = SnakesRollOutcome(
      playerIndex: pIdx,
      diceValue: roll,
      fromSquare: fromSquare,
      landedSquare: target,
      finalSquare: finalSquare,
      stepPath: List<int>.unmodifiable(stepPath),
      climbedLadder: climbedLadder,
      bittenBySnake: bittenBySnake,
      overshotHundred: false,
      tripleSixCancelled: false,
      extraTurnGranted: extraTurn,
      wonMatch: won,
    );

    return SnakesLaddersState(
      board: state.board,
      players: state.players,
      positions: List<int>.unmodifiable(updatedPositions),
      activePlayerIndex:
          (won || extraTurn) ? pIdx : (pIdx + 1) % state.players.length,
      lastDiceValue: roll,
      consecutiveSixes: extraTurn ? nextSixes : 0,
      turnNumber: extraTurn ? state.turnNumber : state.turnNumber + 1,
      diceHistory: updatedHistory,
      laddersClimbed: List<int>.unmodifiable(updatedLadders),
      snakesHit: List<int>.unmodifiable(updatedSnakes),
      rankings: rankings,
      isGameOver: won,
      rngAlgorithmName: state.rngAlgorithmName,
      isRngCryptographic: state.isRngCryptographic,
      lastOutcome: outcome,
    );
  }
}
