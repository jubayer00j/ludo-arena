import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_arena/engine/engine.dart';

List<PlayerConfig> _twoPlayers() => [
      const PlayerConfig(
        id: 'p0',
        slotIndex: 0,
        name: 'Alice',
        type: PlayerType.human,
        color: PlayerColorPalette.red,
      ),
      const PlayerConfig(
        id: 'p1',
        slotIndex: 2,
        name: 'Bob',
        type: PlayerType.bot,
        color: PlayerColorPalette.yellow,
      ),
    ];

void main() {
  group('SnakesLaddersBoardConfig boustrophedon geometry', () {
    test('maps 1..100 cleanly across 10x10 serpentine rows', () {
      const board = SnakesLaddersBoardConfig.standard;
      expect(board.coordForSquare(1), const GridCoord(0, 9));
      expect(board.coordForSquare(10), const GridCoord(9, 9));
      expect(board.coordForSquare(11), const GridCoord(9, 8));
      expect(board.coordForSquare(20), const GridCoord(0, 8));
      expect(board.coordForSquare(91), const GridCoord(9, 0));
      expect(board.coordForSquare(100), const GridCoord(0, 0));

      // Verify all ladders climb up, all snakes slide down, and no overlapping triggers.
      for (final e in board.ladders.entries) {
        expect(e.value, greaterThan(e.key));
        expect(board.snakes.containsKey(e.key), isFalse);
      }
      for (final e in board.snakes.entries) {
        expect(e.value, lessThan(e.key));
      }
    });
  });

  group('SnakesLaddersEngine rules', () {
    test('landing on ladder climbs up and landing on snake slides down', () {
      // Player 0 rolls 4 -> lands on ladder 4 -> climbs to 25!
      // Player 1 rolls 5 -> moves to 5.
      // Player 0 rolls 2 -> moves 25 -> 27 (snake head!) -> slides down to 5!
      final engine = SnakesLaddersEngine(rng: ScriptedDiceRng([4, 5, 2]));
      var state = engine.createInitialState(players: _twoPlayers());

      state = engine.rollAndMove(state);
      expect(state.lastOutcome!.climbedLadder, isTrue);
      expect(state.lastOutcome!.landedSquare, 4);
      expect(state.positions[0], 25);
      expect(state.laddersClimbed[0], 1);
      expect(state.activePlayerIndex, 1);

      state = engine.rollAndMove(state);
      expect(state.positions[1], 5);
      expect(state.activePlayerIndex, 0);

      state = engine.rollAndMove(state);
      expect(state.lastOutcome!.bittenBySnake, isTrue);
      expect(state.lastOutcome!.landedSquare, 27);
      expect(state.positions[0], 5);
      expect(state.snakesHit[0], 1);
    });

    test('exact roll is required to reach 100 and rolling 6 grants extra turn (3x6 cancels)', () {
      final engine = SnakesLaddersEngine(rng: ScriptedDiceRng([6, 6, 6, 5, 3, 2]));
      var state = engine.createInitialState(players: _twoPlayers());

      // 3 consecutive 6s cancels the 3rd roll and passes to player 1!
      state = engine.rollAndMove(state); // 0 -> 6, extra turn
      expect(state.positions[0], 6);
      expect(state.activePlayerIndex, 0);
      state = engine.rollAndMove(state); // 6 -> 12, extra turn
      expect(state.positions[0], 12);
      expect(state.activePlayerIndex, 0);
      state = engine.rollAndMove(state); // 3rd 6 cancelled!
      expect(state.lastOutcome!.tripleSixCancelled, isTrue);
      expect(state.positions[0], 12);
      expect(state.activePlayerIndex, 1);

      // Place Player 1 at square 98 to verify exact roll to 100.
      state = SnakesLaddersState(
        board: state.board,
        players: state.players,
        positions: const [12, 98],
        activePlayerIndex: 1,
        lastDiceValue: state.lastDiceValue,
        consecutiveSixes: 0,
        turnNumber: state.turnNumber,
        diceHistory: state.diceHistory,
        laddersClimbed: state.laddersClimbed,
        snakesHit: state.snakesHit,
        rankings: const [],
        isGameOver: false,
        rngAlgorithmName: state.rngAlgorithmName,
        isRngCryptographic: state.isRngCryptographic,
      );

      // Roll 5 -> 98 + 5 = 103 > 100 -> overshot, stays at 98!
      state = engine.rollAndMove(state);
      expect(state.lastOutcome!.overshotHundred, isTrue);
      expect(state.positions[1], 98);
      expect(state.isGameOver, isFalse);

      // Player 0 rolls 3 -> 12 -> 15.
      state = engine.rollAndMove(state);
      expect(state.positions[0], 15);

      // Player 1 rolls exact 2 -> 98 -> 100 -> WINS!
      state = engine.rollAndMove(state);
      expect(state.lastOutcome!.wonMatch, isTrue);
      expect(state.positions[1], 100);
      expect(state.isGameOver, isTrue);
      expect(state.winnerIndex, 1);
      expect(state.rankings, [1, 0]);
    });

    test('Full 4-player Snakes & Ladders simulation completes cleanly with per-player fairness stats', () {
      final engine = SnakesLaddersEngine(
        rng: ScriptedDiceRng(const [], fallbackSeed: 77),
      );
      final board = BoardConfig.standard4Player;
      final players = List.generate(
        4,
        (i) => PlayerConfig(
          id: 'p$i',
          slotIndex: i,
          name: 'P$i',
          type: PlayerType.bot,
          color: board.slot(i).color,
        ),
      );
      var state = engine.createInitialState(players: players);
      var rolls = 0;
      while (!state.isGameOver && rolls < 1000) {
        rolls++;
        state = engine.rollAndMove(state);
      }
      expect(state.isGameOver, isTrue);
      expect(state.positions[state.winnerIndex!], 100);
      expect(state.rankings.length, 4);

      final perPlayer = state.perPlayerDiceDistribution;
      var total = 0;
      for (final b in perPlayer.values) {
        total += b.values.fold<int>(0, (a, c) => a + c);
      }
      expect(total, state.diceHistory.length);
    });
  });
}
