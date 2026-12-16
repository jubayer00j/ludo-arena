import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_arena/engine/engine.dart';

MatchConfig _fourPlayerClassic() => MatchConfig.localMultiplayer(
      playerCount: 4,
      modeConfig: const GameModeConfig.classic(),
    );

GameState _withTokenProgress(
  GameState state,
  String tokenId,
  int progress,
) {
  final updated = state.tokens
      .map((t) => t.id == tokenId ? t.copyWith(progress: progress) : t)
      .toList(growable: false);
  return state.copyWith(tokens: updated);
}

void main() {
  group('BoardConfig geometry & data-driven architecture', () {
    test('standard 4-player board has 52 unique main track cells and 8 safe cells', () {
      final board = BoardConfig.standard4Player;
      expect(board.gridSize, 15);
      expect(board.maxPlayers, 4);
      expect(board.mainTrackLength, 52);
      expect(board.mainTrackCoords.toSet().length, 52);
      expect(board.safeTrackIndices, {0, 8, 13, 21, 26, 34, 39, 47});

      // Every player's start cell is safe and their progress 50 lands just
      // before their own home column entry.
      for (final slot in board.slots) {
        expect(board.isSafeTrackIndex(slot.startTrackIndex), isTrue);
        expect(slot.homeColumnCoords.length, 5);
        expect(slot.yardSlotCoords.length, 4);
        expect(slot.finishProgress, 56);
        // Home column cells must not overlap main track.
        for (final hc in slot.homeColumnCoords) {
          expect(board.mainTrackCoords.contains(hc), isFalse);
        }
      }
    });

    test('2-player match places players on opposite corners (Red & Yellow)', () {
      final config = MatchConfig.localMultiplayer(playerCount: 2);
      expect(config.players.length, 2);
      expect(config.players[0].slotIndex, 0);
      expect(config.players[1].slotIndex, 2);
    });

    test('6-player hexagonal board runs cleanly through LudoEngine without rewrites', () {
      final hexBoard = BoardConfig.hexagonal6Player();
      expect(hexBoard.maxPlayers, 6);
      expect(hexBoard.mainTrackLength, 78);

      final config = MatchConfig.localMultiplayer(
        playerCount: 6,
        boardConfig: hexBoard,
        modeConfig: const GameModeConfig.quick(),
      );
      final engine = LudoEngine(rng: ScriptedDiceRng([4, 3, 2, 5, 1, 4]));
      var state = engine.createInitialState(config);
      expect(state.players.length, 6);
      expect(state.tokens.length, 24);

      // Cycle through all 6 players taking 1 turn each.
      for (var p = 0; p < 6; p++) {
        expect(state.activePlayerIndex, p);
        state = engine.rollDice(state);
        expect(state.phase, TurnPhase.waitingForMove);
        final moves = engine.getLegalMoves(state);
        expect(moves, isNotEmpty);
        state = engine.applyMove(state, moves.first.tokenId);
      }
      expect(state.activePlayerIndex, 0);
      expect(state.diceHistory.length, 6);
    });
  });

  group('Movement & exact finish rules', () {
    test('tokens in yard require a 6 to deploy onto start square', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([3, 6]));
      var state = engine.createInitialState(_fourPlayerClassic());

      // Player 0 rolls 3 with all tokens in yard -> no moves, turn skips to player 1.
      state = engine.rollDice(state);
      expect(
        state.lastEvents.any((e) => e is TurnSkippedNoMovesEvent),
        isTrue,
      );
      expect(state.activePlayerIndex, 1);
      expect(state.phase, TurnPhase.waitingForRoll);

      // Player 1 rolls 6 -> all 4 tokens can enter start square (progress 0).
      state = engine.rollDice(state);
      expect(state.phase, TurnPhase.waitingForMove);
      final moves = engine.getLegalMoves(state);
      expect(moves.length, 4);
      expect(moves.every((m) => m.isEntryFromYard && m.toProgress == 0), isTrue);

      state = engine.applyMove(state, moves.first.tokenId);
      final movedToken = state.tokenById(moves.first.tokenId);
      expect(movedToken.progress, 0);
      expect(movedToken.trackIndex(state.boardConfig), 13); // Green start
    });

    test('token enters private home column after progress 50 and requires exact roll to finish', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([5, 4, 3, 2]));
      var state = engine.createInitialState(_fourPlayerClassic());
      // Place p0_t0 at progress 49 (one step before turn cell 50).
      state = _withTokenProgress(state, 'p0_t0', 49);

      // Roll 5 -> moves 49 -> 54 (inside Red home column, 2 steps from finish 56).
      state = engine.rollDice(state);
      final move1 = engine.getLegalMoves(state).single;
      expect(move1.entersHomeColumn, isTrue);
      expect(move1.toProgress, 54);
      expect(move1.stepPath, [50, 51, 52, 53, 54]);
      state = engine.applyMove(state, 'p0_t0');
      expect(state.tokenById('p0_t0').isInHomeColumn(state.boardConfig), isTrue);

      // Advance back to Player 0 by forcing activePlayerIndex = 0 for focused test.
      state = state.copyWith(activePlayerIndex: 0);

      // Roll 4 -> 54 + 4 = 58 > 56 -> illegal, turn skipped!
      state = engine.rollDice(state);
      expect(state.lastEvents.any((e) => e is TurnSkippedNoMovesEvent), isTrue);

      // Roll 3 -> 54 + 3 = 57 > 56 -> illegal, turn skipped!
      state = state.copyWith(activePlayerIndex: 0);
      state = engine.rollDice(state);
      expect(state.lastEvents.any((e) => e is TurnSkippedNoMovesEvent), isTrue);

      // Roll 2 -> 54 + 2 = 56 -> exact finish!
      state = state.copyWith(activePlayerIndex: 0);
      state = engine.rollDice(state);
      final finishMove = engine.getLegalMoves(state).single;
      expect(finishMove.reachesHome, isTrue);
      expect(finishMove.toProgress, 56);
      state = engine.applyMove(state, 'p0_t0');

      expect(state.tokenById('p0_t0').isFinished(state.boardConfig), isTrue);
      expect(state.finishedCountForPlayer(0), 1);
      expect(state.lastEvents.any((e) => e is TokenFinishedEvent), isTrue);
      // Extra turn granted on reaching home.
      expect(state.activePlayerIndex, 0);
      expect(
        state.lastEvents.any(
          (e) =>
              e is ExtraTurnGrantedEvent &&
              e.reason == ExtraTurnReason.tokenFinished,
        ),
        isTrue,
      );
    });
  });

  group('Capture & safe zone rules', () {
    test('landing on opponent on non-safe track cell captures token and grants extra turn', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([4]));
      var state = engine.createInitialState(_fourPlayerClassic());
      // Red (slot 0, start 0) at progress 1 -> track 1. Rolling 4 lands on track 5 (non-safe).
      // Green (slot 1, start 13): track 5 corresponds to progress (5 - 13 + 52) = 44.
      state = _withTokenProgress(state, 'p0_t0', 1);
      state = _withTokenProgress(state, 'p1_t0', 44);
      expect(state.tokenById('p1_t0').trackIndex(state.boardConfig), 5);

      state = engine.rollDice(state);
      final move = engine.getLegalMoves(state).single;
      expect(move.isCapture, isTrue);
      expect(move.capturedTokenIds, ['p1_t0']);

      state = engine.applyMove(state, 'p0_t0');
      expect(state.tokenById('p0_t0').progress, 5);
      expect(state.tokenById('p1_t0').isInYard, isTrue);
      expect(state.statsByPlayer[0].capturesMade, 1);
      expect(state.statsByPlayer[1].timesCaptured, 1);
      expect(state.activePlayerIndex, 0); // Bonus turn!
      expect(state.lastEvents.any((e) => e is TokenCapturedEvent), isTrue);
      expect(
        state.lastEvents.any(
          (e) =>
              e is ExtraTurnGrantedEvent && e.reason == ExtraTurnReason.capture,
        ),
        isTrue,
      );
    });

    test('star safe cells and start safe cells protect opponent tokens from capture', () {
      // Test star safe cell (track index 8) and Green start safe cell (track index 13).
      final engine = LudoEngine(rng: ScriptedDiceRng([3, 5]));
      var state = engine.createInitialState(_fourPlayerClassic());
      // Red at progress 5 -> +3 lands on track 8 (star safe).
      // Green at track 8 -> progress (8 - 13 + 52) = 47.
      state = _withTokenProgress(state, 'p0_t0', 5);
      state = _withTokenProgress(state, 'p1_t0', 47);
      // Also Green at start square (track 13 -> progress 0).
      state = _withTokenProgress(state, 'p1_t1', 0);

      state = engine.rollDice(state);
      final moveToStar = engine.getLegalMoves(state).single;
      expect(moveToStar.landsOnSafeCell, isTrue);
      expect(moveToStar.isCapture, isFalse);

      state = engine.applyMove(state, 'p0_t0');
      // Both tokens coexist on safe star cell 8.
      expect(state.tokenById('p0_t0').trackIndex(state.boardConfig), 8);
      expect(state.tokenById('p1_t0').trackIndex(state.boardConfig), 8);
      expect(state.activePlayerIndex, 1); // No bonus turn since no capture.

      // Now Red moves +5 from track 8 -> track 13 (Green start square, safe).
      state = state.copyWith(activePlayerIndex: 0);
      state = engine.rollDice(state);
      final moveToStart = engine.getLegalMoves(state).single;
      expect(moveToStart.landsOnSafeCell, isTrue);
      expect(moveToStart.isCapture, isFalse);

      state = engine.applyMove(state, 'p0_t0');
      expect(state.tokenById('p0_t0').trackIndex(state.boardConfig), 13);
      expect(state.tokenById('p1_t1').trackIndex(state.boardConfig), 13);
    });
  });

  group('Extra turn & triple-6 cancellation rules', () {
    test('rolling 6 grants extra turn; three consecutive 6s cancels turn immediately', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([6, 6, 6]));
      var state = engine.createInitialState(_fourPlayerClassic());

      // 1st six: deploy p0_t0 -> extra turn for player 0.
      state = engine.rollDice(state);
      expect(state.consecutiveSixes, 1);
      state = engine.applyMove(state, 'p0_t0');
      expect(state.activePlayerIndex, 0);
      expect(
        state.lastEvents.any(
          (e) =>
              e is ExtraTurnGrantedEvent &&
              e.reason == ExtraTurnReason.rolledSix,
        ),
        isTrue,
      );

      // 2nd six: move p0_t0 from 0 -> 6 -> extra turn for player 0.
      state = engine.rollDice(state);
      expect(state.consecutiveSixes, 2);
      state = engine.applyMove(state, 'p0_t0');
      expect(state.activePlayerIndex, 0);
      expect(state.tokenById('p0_t0').progress, 6);

      // 3rd consecutive six: turn cancelled immediately! No move allowed.
      state = engine.rollDice(state);
      expect(
        state.lastEvents.any((e) => e is TurnCancelledThreeSixesEvent),
        isTrue,
      );
      expect(state.activePlayerIndex, 1);
      expect(state.phase, TurnPhase.waitingForRoll);
      expect(state.consecutiveSixes, 0);
      expect(state.diceHistory.last.wasTripleSixCancelled, isTrue);
      // p0_t0 did not move further.
      expect(state.tokenById('p0_t0').progress, 6);
    });
  });

  group('Win conditions (Classic & Quick modes)', () {
    test('Classic mode wins when all 4 tokens reach home', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([2]));
      var state = engine.createInitialState(_fourPlayerClassic());
      state = _withTokenProgress(state, 'p0_t0', 56);
      state = _withTokenProgress(state, 'p0_t1', 56);
      state = _withTokenProgress(state, 'p0_t2', 56);
      state = _withTokenProgress(state, 'p0_t3', 54);

      state = engine.rollDice(state);
      state = engine.applyMove(state, 'p0_t3');

      expect(state.isGameOver, isTrue);
      expect(state.winnerIndex, 0);
      expect(state.rankings.first, 0);
      expect(state.rankings.length, 4);
      expect(state.lastEvents.any((e) => e is GameOverEvent), isTrue);
    });

    test('Quick mode starts with 1 deployed token and wins at 2 tokens home', () {
      final config = MatchConfig.localMultiplayer(
        playerCount: 4,
        modeConfig: const GameModeConfig.quick(),
      );
      final engine = LudoEngine(rng: ScriptedDiceRng([1]));
      var state = engine.createInitialState(config);

      // Each player starts with 1 token at progress 0 and 3 in yard.
      for (var p = 0; p < 4; p++) {
        final tokens = state.tokensForPlayer(p);
        expect(tokens.where((t) => t.progress == 0).length, 1);
        expect(tokens.where((t) => t.isInYard).length, 3);
      }

      state = _withTokenProgress(state, 'p0_t0', 56);
      state = _withTokenProgress(state, 'p0_t1', 55);
      state = engine.rollDice(state);
      state = engine.applyMove(state, 'p0_t1');

      expect(state.isGameOver, isTrue);
      expect(state.winnerIndex, 0);
    });
  });

  group('Fairness (CSPRNG Dice)', () {
    test('FairDiceRng is cryptographic and produces unbiased 1..6 distribution', () {
      final rng = FairDiceRng();
      expect(rng.isCryptographic, isTrue);

      const totalRolls = 6000;
      final counts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};
      for (var i = 0; i < totalRolls; i++) {
        final v = rng.nextRoll();
        expect(v, inInclusiveRange(1, 6));
        counts[v] = counts[v]! + 1;
      }

      // Chi-square sanity check (5 dof, p < 0.0001 threshold is ~25.7; use 35
      // to guarantee zero flaky failures while still catching any bias).
      const expected = totalRolls / 6.0;
      var chiSquare = 0.0;
      for (final c in counts.values) {
        final diff = c - expected;
        chiSquare += (diff * diff) / expected;
      }
      expect(chiSquare, lessThan(35.0));
    });
  });
}
