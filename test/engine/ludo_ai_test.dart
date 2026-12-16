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
  group('LudoAi strongest tactical decision making', () {
    test('AI always chooses an immediate match-winning move', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([2]));
      const ai = LudoAi();
      var state = engine.createInitialState(MatchConfig.vsBots());
      state = _withProgress(state, {
        'p0_t0': 56,
        'p0_t1': 56,
        'p0_t2': 56,
        'p0_t3': 54,
      });

      state = engine.rollDice(state);
      final moves = engine.getLegalMoves(state);
      final chosen = ai.chooseMove(state: state, legalMoves: moves);
      expect(chosen.tokenId, 'p0_t3');
      expect(chosen.reachesHome, isTrue);
    });

    test('AI prioritizes capturing an advanced opponent over a plain advance', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([3]));
      const ai = LudoAi();
      var state = engine.createInitialState(MatchConfig.vsBots());
      state = _withProgress(state, {
        'p0_t0': 2,
        'p0_t1': 20,
        'p1_t0': 44, // Green track index = (13 + 44) % 52 = 5
      });

      state = engine.rollDice(state);
      final moves = engine.getLegalMoves(state);
      expect(moves.length, 2);

      final chosen = ai.chooseMove(state: state, legalMoves: moves);
      expect(chosen.tokenId, 'p0_t0');
      expect(chosen.isCapture, isTrue);
    });

    test('AI rescues an advanced threatened token into safety over exposing a safe token', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([3]));
      const ai = LudoAi();
      var state = engine.createInitialState(MatchConfig.vsBots());
      state = _withProgress(state, {
        'p0_t0': 49,
        'p0_t1': 8,
        'p1_t0': 34, // Green at track 47 threatening Red at track 49
      });

      state = engine.rollDice(state);
      final moves = engine.getLegalMoves(state);
      expect(moves.length, 2);

      final chosen = ai.chooseMove(state: state, legalMoves: moves);
      expect(chosen.tokenId, 'p0_t0');
      expect(chosen.entersHomeColumn, isTrue);
    });

    test('Full 4-bot match simulation completes cleanly without deadlocks', () {
      final engine = LudoEngine(rng: ScriptedDiceRng(const [], fallbackSeed: 123));
      const ai = LudoAi();
      final board = BoardConfig.standard4Player;
      final config = MatchConfig(
        boardConfig: board,
        modeConfig: const GameModeConfig.classic(),
        players: List.generate(
          4,
          (i) => PlayerConfig(
            id: 'b$i',
            slotIndex: i,
            name: 'Bot $i',
            type: PlayerType.bot,
            color: board.slot(i).color,
          ),
        ),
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
          final move = ai.chooseMove(state: state, legalMoves: moves);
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
