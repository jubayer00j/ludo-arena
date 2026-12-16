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
  group('Team Mode (2v2) rules', () {
    test('partners sit opposite (Red+Yellow = Team 0, Green+Blue = Team 1)', () {
      final config = MatchConfig.team2v2();
      expect(config.modeConfig.isTeamMode, isTrue);
      expect(config.players.length, 4);
      expect(config.players[0].teamId, 0); // Red
      expect(config.players[2].teamId, 0); // Yellow
      expect(config.players[1].teamId, 1); // Green
      expect(config.players[3].teamId, 1); // Blue
      expect(config.players[0].isTeammateOf(config.players[2]), isTrue);
      expect(config.players[1].isTeammateOf(config.players[3]), isTrue);
      expect(config.players[0].isTeammateOf(config.players[1]), isFalse);
    });

    test('teammates cannot capture each other on non-safe squares and share cells safely', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([4]));
      var state = engine.createInitialState(MatchConfig.team2v2());

      // Red (slot 0, start 0) at progress 1 -> +4 lands on track 5 (non-safe).
      // Yellow (slot 2, start 26, Red's teammate!) at track 5 -> progress (5 - 26 + 52) = 31.
      state = _withProgress(state, {
        'p0_t0': 1,
        'p2_t0': 31,
      });
      expect(state.tokenById('p2_t0').trackIndex(state.boardConfig), 5);

      state = engine.rollDice(state);
      final move = engine.getLegalMoves(state).single;
      expect(move.isCapture, isFalse);
      expect(move.capturedTokenIds, isEmpty);

      state = engine.applyMove(state, 'p0_t0');
      // Both teammates coexist safely on track 5!
      expect(state.tokenById('p0_t0').trackIndex(state.boardConfig), 5);
      expect(state.tokenById('p2_t0').trackIndex(state.boardConfig), 5);
      expect(state.statsByPlayer[0].capturesMade, 0);
    });

    test('teammates CAN still capture opponents from the other team', () {
      final engine = LudoEngine(rng: ScriptedDiceRng([4]));
      var state = engine.createInitialState(MatchConfig.team2v2());

      // Red (Team 0) at progress 1 -> +4 lands on track 5.
      // Green (Team 1, opponent) at track 5 -> progress (5 - 13 + 52) = 44.
      state = _withProgress(state, {
        'p0_t0': 1,
        'p1_t0': 44,
      });

      state = engine.rollDice(state);
      final move = engine.getLegalMoves(state).single;
      expect(move.isCapture, isTrue);
      expect(move.capturedTokenIds, ['p1_t0']);

      state = engine.applyMove(state, 'p0_t0');
      expect(state.tokenById('p1_t0').isInYard, isTrue);
      expect(state.activePlayerIndex, 0); // Bonus turn on enemy capture!
    });

    test('finishing own 4 tokens does NOT end match; finished player plays partner tokens until both finish', () {
      // Roll 2 for Red to finish own 4th token -> bonus turn on home finish ->
      // roll 3 for Red to move Yellow's (partner's) token from 53 -> 56 -> Team 0 wins!
      final engine = LudoEngine(rng: ScriptedDiceRng([2, 3]));
      var state = engine.createInitialState(MatchConfig.team2v2());
      state = _withProgress(state, {
        'p0_t0': 56,
        'p0_t1': 56,
        'p0_t2': 56,
        'p0_t3': 54, // +2 finishes Red's own 4th token
        'p2_t0': 56,
        'p2_t1': 56,
        'p2_t2': 56,
        'p2_t3': 53, // Yellow (Red's partner) needs +3 to finish!
      });

      // Red rolls 2 and finishes their 4th token.
      state = engine.rollDice(state);
      state = engine.applyMove(state, 'p0_t3');

      // Match must NOT be over yet because partner Yellow still has 1 token left!
      expect(state.isGameOver, isFalse);
      expect(state.hasPlayerFinishedOwnTokens(0), isTrue);
      expect(state.isPlayingForPartner(0), isTrue);
      expect(state.controlledTokenOwnerFor(0), 2);
      // Red keeps bonus turn on reaching home, now rolling for Yellow's token!
      expect(state.activePlayerIndex, 0);

      // Red rolls 3 -> legal move is partner Yellow's p2_t3!
      state = engine.rollDice(state);
      final partnerMove = engine.getLegalMoves(state).single;
      expect(partnerMove.tokenId, 'p2_t3');
      expect(partnerMove.isPartnerMove, isTrue);
      expect(partnerMove.tokenOwnerIndex, 2);

      state = engine.applyMove(state, 'p2_t3');

      // Now BOTH partners (Red & Yellow) finished -> Team 0 wins!
      expect(state.isGameOver, isTrue);
      expect(state.winningTeamId, 0);
      expect(state.rankings.take(2).toSet(), {0, 2});
      expect(
        state.lastEvents.any(
          (e) => e is GameOverEvent && e.winningTeamId == 0,
        ),
        isTrue,
      );
    });

    test('Full 4-bot Team 2v2 simulation finishes cleanly with both winning partners at 4/4', () {
      final engine = LudoEngine(rng: ScriptedDiceRng(const [], fallbackSeed: 99));
      const ai = LudoAi();
      var state = engine.createInitialState(
        MatchConfig.team2v2(
          seatTypes: const [
            PlayerType.bot,
            PlayerType.bot,
            PlayerType.bot,
            PlayerType.bot,
          ],
        ),
      );

      var steps = 0;
      while (!state.isGameOver && steps < 6000) {
        steps++;
        if (state.phase == TurnPhase.waitingForRoll) {
          state = engine.rollDice(state);
        } else if (state.phase == TurnPhase.waitingForMove) {
          final moves = engine.getLegalMoves(state);
          final chosen = ai.chooseMove(state: state, legalMoves: moves);
          state = engine.applyMove(state, chosen.tokenId);
        }
      }

      expect(state.isGameOver, isTrue);
      expect(state.winningTeamId, anyOf(0, 1));
      final winTeam = state.winningTeamId!;
      for (var i = 0; i < 4; i++) {
        if (state.players[i].teamId == winTeam) {
          expect(state.finishedCountForPlayer(i), 4);
        }
      }
      // Verify per-player fairness stats sum equals total dice history.
      final perPlayer = state.perPlayerDiceDistribution;
      var sum = 0;
      for (final bucket in perPlayer.values) {
        for (final c in bucket.values) {
          sum += c;
        }
      }
      expect(sum, state.diceHistory.length);
    });
  });
}
