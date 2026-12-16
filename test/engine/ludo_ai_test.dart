import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_arena/engine/engine.dart';

GameState _withProgress(GameState state, Map<String, int> updates) {
  final tokens = state.tokens.map((t) {
    final next = updates[t.id];
    return next != null ? t.copyWith(progress: next) : t;
  }).toList(growable: false);
  return state.copyWith(tokens: tokens);
}

void main() {
  group('LudoAi tactical decision making', () {
    test('Hard AI always chooses an immediate match-winning move', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([2]));
      final ai = LudoAi(random: math.Random(1));
      var state = engine.createInitialState(
        MatchConfig.vsBots(botDifficulty: PlayerType.botHard),
      );
      state = _withProgress(state, {
        'p0_t0': 56,
        'p0_t1': 56,
        'p0_t2': 56,
        'p0_t3': 54, // +2 wins immediately
      });
      // Also make p0_t3 compete against a capture? Add another token on track:
      state = _withProgress(state, {
        'p0_t0': 56,
        'p0_t1': 56,
        'p0_t2': 10, // could move 10->12
        'p0_t3': 54, // +2 reaches home (56)
      });
      // Quick mode needs 2 tokens home; p0 already has 2? Use classic where 3 finished + 1 at 54!
      state = _withProgress(state, {
        'p0_t0': 56,
        'p0_t1': 56,
        'p0_t2': 56,
        'p0_t3': 54,
      });

      state = engine.rollDice(state);
      final moves = engine.getLegalMoves(state);
      final chosen = ai.chooseMove(
        state: state,
        legalMoves: moves,
        difficulty: PlayerType.botHard,
      );
      expect(chosen.tokenId, 'p0_t3');
      expect(chosen.reachesHome, isTrue);
    });

    test('Hard AI prioritizes capturing an advanced opponent over a plain advance', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([3]));
      final ai = LudoAi(random: math.Random(7));
      var state = engine.createInitialState(
        MatchConfig.vsBots(botDifficulty: PlayerType.botHard),
      );
      // Red token 0 at progress 2 -> +3 lands on track 5 (captures Green at progress 44 -> track 5!).
      // Red token 1 at progress 20 -> +3 lands on empty non-safe track 23.
      state = _withProgress(state, {
        'p0_t0': 2,
        'p0_t1': 20,
        'p1_t0': 44, // Green track index = (13 + 44) % 52 = 5
      });

      state = engine.rollDice(state);
      final moves = engine.getLegalMoves(state);
      expect(moves.length, 2);

      final chosen = ai.chooseMove(
        state: state,
        legalMoves: moves,
        difficulty: PlayerType.botHard,
      );
      expect(chosen.tokenId, 'p0_t0');
      expect(chosen.isCapture, isTrue);
    });

    test('Hard AI rescues an advanced threatened token into safety over exposing a safe token', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([3]));
      final ai = LudoAi(random: math.Random(9));
      var state = engine.createInitialState(
        MatchConfig.vsBots(botDifficulty: PlayerType.botHard),
      );
      // Red token 0 at progress 49 (track 49, non-safe) with Green right behind at track 47!
      // Moving +3 takes Red token 0 to progress 52 (permanently safe Red home column!).
      // Red token 1 is currently safe at track 8 (star cell); +3 moves to track 11 (non-safe).
      // Green at track 47 -> progress (47 - 13 + 52) % 52 = 34.
      state = _withProgress(state, {
        'p0_t0': 49,
        'p0_t1': 8,
        'p1_t0': 34,
      });

      state = engine.rollDice(state);
      final moves = engine.getLegalMoves(state);
      expect(moves.length, 2);

      final chosen = ai.chooseMove(
        state: state,
        legalMoves: moves,
        difficulty: PlayerType.botHard,
      );
      expect(chosen.tokenId, 'p0_t0');
      expect(chosen.entersHomeColumn, isTrue);
    });

    test('Full 4-bot match simulation completes cleanly without deadlocks', () {
      final engine = LudoEngine(rng: ScriptedDiceRng(const [], fallbackSeed: 123));
      final ai = LudoAi(random: math.Random(123));
      final board = BoardConfig.standard4Player;
      final config = MatchConfig(
        boardConfig: board,
        modeConfig: const GameModeConfig.classic(),
        players: [
          PlayerConfig(
            id: 'b0',
            slotIndex: 0,
            name: 'Bot Hard',
            type: PlayerType.botHard,
            color: board.slot(0).color,
          ),
          PlayerConfig(
            id: 'b1',
            slotIndex: 1,
            name: 'Bot Med',
            type: PlayerType.botMedium,
            color: board.slot(1).color,
          ),
          PlayerConfig(
            id: 'b2',
            slotIndex: 2,
            name: 'Bot Easy',
            type: PlayerType.botEasy,
            color: board.slot(2).color,
          ),
          PlayerConfig(
            id: 'b3',
            slotIndex: 3,
            name: 'Bot Hard 2',
            type: PlayerType.botHard,
            color: board.slot(3).color,
          ),
        ],
      );

      var state = engine.createInitialState(config);
      var steps = 0;
      const maxSteps = 4000;

      while (!state.isGameOver && steps < maxSteps) {
        steps++;
        if (state.phase == TurnPhase.waitingForRoll) {
          state = engine.rollDice(state);
        } else if (state.phase == TurnPhase.waitingForMove) {
          final moves = engine.getLegalMoves(state);
          expect(moves, isNotEmpty);
          final move = ai.chooseMove(
            state: state,
            legalMoves: moves,
            difficulty: state.activePlayer.type,
          );
          state = engine.applyMove(state, move.tokenId);
        }
      }

      expect(state.isGameOver, isTrue);
      expect(state.winnerIndex, isNotNull);
      expect(state.rankings.length, 4);
      expect(state.finishedCountForPlayer(state.winnerIndex!), 4);
    });
  });
}
