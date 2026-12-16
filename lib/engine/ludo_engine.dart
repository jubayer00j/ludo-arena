import 'models/dice.dart';
import 'models/game_event.dart';
import 'models/game_mode.dart';
import 'models/game_move.dart';
import 'models/game_state.dart';
import 'models/player.dart';
import 'models/token.dart';

/// Pure, stateless Ludo rules engine with zero Flutter/UI dependencies.
///
/// Supports Classic, Quick, Team 2v2 (opposite corners partner, no friendly
/// captures, finished player plays partner's tokens until both finish), and
/// 5–6 player data-driven boards. Dice outcomes come strictly from [DiceRng]
/// with zero AI or player bias.
class LudoEngine {
  LudoEngine({DiceRng? rng, DateTime Function()? clock})
      : _rng = rng ?? FairDiceRng(),
        _clock = clock ?? DateTime.now;

  final DiceRng _rng;
  final DateTime Function() _clock;

  DiceRng get rng => _rng;

  /// Creates the starting snapshot for a match.
  GameState createInitialState(MatchConfig config) {
    final board = config.boardConfig;
    final mode = config.modeConfig;
    final players = List<PlayerConfig>.unmodifiable(config.players);

    if (players.length < 2 || players.length > board.maxPlayers) {
      throw ArgumentError(
        'Player count (${players.length}) must be between 2 and ${board.maxPlayers} '
        'for board ${board.id}.',
      );
    }

    if (mode.isTeamMode) {
      if (players.length != 4) {
        throw ArgumentError('Team 2v2 mode requires exactly 4 players.');
      }
      final teamCounts = <int, int>{};
      for (final p in players) {
        if (p.teamId == null) {
          throw ArgumentError('All players in Team 2v2 mode must have a teamId.');
        }
        teamCounts[p.teamId!] = (teamCounts[p.teamId!] ?? 0) + 1;
      }
      if (teamCounts.length != 2 || teamCounts.values.any((c) => c != 2)) {
        throw ArgumentError(
          'Team 2v2 mode requires 2 teams of 2 players each.',
        );
      }
    }

    final usedSlots = <int>{};
    for (final p in players) {
      if (p.slotIndex < 0 || p.slotIndex >= board.maxPlayers) {
        throw ArgumentError(
          'Invalid slotIndex ${p.slotIndex} for board ${board.id}.',
        );
      }
      if (!usedSlots.add(p.slotIndex)) {
        throw ArgumentError('Duplicate slotIndex ${p.slotIndex}.');
      }
    }

    if (mode.tokensToWin < 1 || mode.tokensToWin > board.tokensPerPlayer) {
      throw RangeError.range(
        mode.tokensToWin,
        1,
        board.tokensPerPlayer,
        'tokensToWin',
      );
    }
    if (mode.initialDeployedTokens < 0 ||
        mode.initialDeployedTokens > board.tokensPerPlayer) {
      throw RangeError.range(
        mode.initialDeployedTokens,
        0,
        board.tokensPerPlayer,
        'initialDeployedTokens',
      );
    }

    final tokens = <LudoToken>[];
    for (var pIdx = 0; pIdx < players.length; pIdx++) {
      final player = players[pIdx];
      for (var tIdx = 0; tIdx < board.tokensPerPlayer; tIdx++) {
        final startProgress = tIdx < mode.initialDeployedTokens ? 0 : -1;
        tokens.add(
          LudoToken(
            id: 'p${pIdx}_t$tIdx',
            playerIndex: pIdx,
            slotIndex: player.slotIndex,
            localIndex: tIdx,
            progress: startProgress,
          ),
        );
      }
    }

    return GameState(
      boardConfig: board,
      modeConfig: mode,
      players: players,
      tokens: List<LudoToken>.unmodifiable(tokens),
      activePlayerIndex: 0,
      phase: TurnPhase.waitingForRoll,
      lastDiceValue: null,
      consecutiveSixes: 0,
      turnNumber: 1,
      diceHistory: const [],
      statsByPlayer: List<PlayerStats>.unmodifiable(
        List<PlayerStats>.generate(players.length, (_) => const PlayerStats()),
      ),
      rankings: const [],
      lastEvents: const [],
      rngAlgorithmName: _rng.algorithmName,
      isRngCryptographic: _rng.isCryptographic,
    );
  }

  /// Rolls the die for the active player and transitions the turn phase.
  GameState rollDice(GameState state) {
    if (state.phase != TurnPhase.waitingForRoll) {
      throw StateError(
        'Cannot roll dice during phase ${state.phase}. Expected waitingForRoll.',
      );
    }

    final roll = _rng.nextRoll();
    if (roll < 1 || roll > 6) {
      throw StateError('DiceRng returned out-of-range value: $roll');
    }

    final pIdx = state.activePlayerIndex;
    final player = state.players[pIdx];
    final nextSixes = roll == 6 ? state.consecutiveSixes + 1 : 0;
    final tripleSixCancelled =
        roll == 6 && nextSixes >= 3 && state.modeConfig.cancelTurnOnThreeSixes;

    final updatedStats = List<PlayerStats>.from(state.statsByPlayer);
    final oldStats = updatedStats[pIdx];
    updatedStats[pIdx] = oldStats.copyWith(
      totalRolls: oldStats.totalRolls + 1,
      sixesRolled: oldStats.sixesRolled + (roll == 6 ? 1 : 0),
    );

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

    final events = <GameEvent>[
      DiceRolledEvent(
        playerIndex: pIdx,
        value: roll,
        consecutiveSixes: nextSixes,
      ),
    ];

    if (tripleSixCancelled) {
      events.add(TurnCancelledThreeSixesEvent(playerIndex: pIdx));
      final nextPlayer = _nextActivePlayerIndex(state, pIdx, state.rankings);
      return state.copyWith(
        activePlayerIndex: nextPlayer,
        phase: TurnPhase.waitingForRoll,
        lastDiceValue: roll,
        consecutiveSixes: 0,
        turnNumber: state.turnNumber + 1,
        diceHistory: updatedHistory,
        statsByPlayer: List<PlayerStats>.unmodifiable(updatedStats),
        lastEvents: List<GameEvent>.unmodifiable(events),
      );
    }

    final rolledState = state.copyWith(
      lastDiceValue: roll,
      consecutiveSixes: nextSixes,
      diceHistory: updatedHistory,
      statsByPlayer: List<PlayerStats>.unmodifiable(updatedStats),
    );

    final legalMoves = getLegalMoves(rolledState, overrideDice: roll);
    if (legalMoves.isEmpty) {
      events.add(TurnSkippedNoMovesEvent(playerIndex: pIdx, diceValue: roll));
      final nextPlayer = _nextActivePlayerIndex(
        rolledState,
        pIdx,
        rolledState.rankings,
      );
      return rolledState.copyWith(
        activePlayerIndex: nextPlayer,
        phase: TurnPhase.waitingForRoll,
        consecutiveSixes: 0,
        turnNumber: state.turnNumber + 1,
        lastEvents: List<GameEvent>.unmodifiable(events),
      );
    }

    return rolledState.copyWith(
      phase: TurnPhase.waitingForMove,
      lastEvents: List<GameEvent>.unmodifiable(events),
    );
  }

  /// Returns all legal moves for the active player (or their partner's tokens
  /// if the active player already finished all of their own tokens in Team 2v2).
  List<GameMove> getLegalMoves(GameState state, {int? overrideDice}) {
    if (state.isGameOver) return const [];
    final dice = overrideDice ?? state.lastDiceValue;
    if (dice == null || dice < 1 || dice > 6) return const [];

    final board = state.boardConfig;
    final pIdx = state.activePlayerIndex;
    final controlledOwnerIdx = state.controlledTokenOwnerFor(pIdx);
    final movingTeamOwner = state.players[controlledOwnerIdx];
    final moves = <GameMove>[];

    for (final token in state.tokens) {
      if (token.playerIndex != controlledOwnerIdx) continue;
      final slot = board.slot(token.slotIndex);
      if (token.progress >= slot.finishProgress) continue;

      final bool isEntry;
      final int toProgress;
      final List<int> stepPath;

      if (token.isInYard) {
        if (dice != 6) continue;
        isEntry = true;
        toProgress = 0;
        stepPath = const [0];
      } else {
        isEntry = false;
        toProgress = token.progress + dice;
        if (toProgress > slot.finishProgress) continue;
        stepPath = [
          for (var p = token.progress + 1; p <= toProgress; p++) p,
        ];
      }

      final targetTrackIdx = board.trackIndexFor(token.slotIndex, toProgress);
      final reachesHome = toProgress == slot.finishProgress;
      final entersHomeColumn = token.progress <= slot.stepsBeforeHomeColumn &&
          toProgress > slot.stepsBeforeHomeColumn &&
          !reachesHome;

      final landsOnSafeCell = reachesHome ||
          toProgress > slot.stepsBeforeHomeColumn ||
          (targetTrackIdx != null && board.isSafeTrackIndex(targetTrackIdx));

      final capturedTokenIds = <String>[];
      if (targetTrackIdx != null && !board.isSafeTrackIndex(targetTrackIdx)) {
        for (final other in state.tokens) {
          if (other.playerIndex == controlledOwnerIdx) continue;
          // In Team Mode, teammates NEVER capture each other and share cells safely.
          if (state.modeConfig.isTeamMode &&
              movingTeamOwner.isTeammateOf(state.players[other.playerIndex])) {
            continue;
          }
          if (other.trackIndex(board) == targetTrackIdx) {
            capturedTokenIds.add(other.id);
          }
        }
      }

      moves.add(
        GameMove(
          tokenId: token.id,
          playerIndex: pIdx,
          tokenOwnerIndex: controlledOwnerIdx,
          fromProgress: token.progress,
          toProgress: toProgress,
          diceValue: dice,
          isEntryFromYard: isEntry,
          capturedTokenIds: List<String>.unmodifiable(capturedTokenIds),
          reachesHome: reachesHome,
          landsOnSafeCell: landsOnSafeCell,
          entersHomeColumn: entersHomeColumn,
          stepPath: List<int>.unmodifiable(stepPath),
        ),
      );
    }

    return List<GameMove>.unmodifiable(moves);
  }

  /// Applies a validated move for [tokenId] and advances turn/win state.
  GameState applyMove(GameState state, String tokenId) {
    if (state.phase != TurnPhase.waitingForMove) {
      throw StateError(
        'Cannot apply move during phase ${state.phase}. Expected waitingForMove.',
      );
    }

    final legalMoves = getLegalMoves(state);
    final moveIndex = legalMoves.indexWhere((m) => m.tokenId == tokenId);
    if (moveIndex == -1) {
      throw ArgumentError(
        'Token $tokenId does not have a legal move in the current state.',
      );
    }
    final move = legalMoves[moveIndex];
    final pIdx = state.activePlayerIndex;
    final ownerIdx = move.tokenOwnerIndex;
    final board = state.boardConfig;
    final mode = state.modeConfig;
    final capturedSet = move.capturedTokenIds.toSet();

    final updatedStats = List<PlayerStats>.from(state.statsByPlayer);
    final updatedTokens = <LudoToken>[];
    for (final token in state.tokens) {
      if (token.id == move.tokenId) {
        updatedTokens.add(token.copyWith(progress: move.toProgress));
      } else if (capturedSet.contains(token.id)) {
        updatedTokens.add(token.copyWith(progress: -1));
        final victimStats = updatedStats[token.playerIndex];
        updatedStats[token.playerIndex] = victimStats.copyWith(
          timesCaptured: victimStats.timesCaptured + 1,
        );
      } else {
        updatedTokens.add(token);
      }
    }

    final events = <GameEvent>[TokenMovedEvent(move: move)];

    if (move.isCapture) {
      updatedStats[pIdx] = updatedStats[pIdx].copyWith(
        capturesMade:
            updatedStats[pIdx].capturesMade + move.capturedTokenIds.length,
      );
      final movedToken =
          updatedTokens.firstWhere((t) => t.id == move.tokenId);
      final trackIdx = movedToken.trackIndex(board)!;
      events.add(
        TokenCapturedEvent(
          capturingPlayerIndex: pIdx,
          capturingTokenId: move.tokenId,
          capturedTokenIds: move.capturedTokenIds,
          trackIndex: trackIdx,
        ),
      );
    }

    final ownerFinishedCount = updatedTokens
        .where((t) => t.playerIndex == ownerIdx && t.isFinished(board))
        .length;

    if (move.reachesHome) {
      updatedStats[ownerIdx] = updatedStats[ownerIdx].copyWith(
        tokensFinished: ownerFinishedCount,
      );
      events.add(
        TokenFinishedEvent(
          playerIndex: ownerIdx,
          tokenId: move.tokenId,
          finishedCount: ownerFinishedCount,
        ),
      );
    }

    final updatedRankings = List<int>.from(state.rankings);
    var ownerJustFinished = false;
    if (ownerFinishedCount >= mode.tokensToWin &&
        !updatedRankings.contains(ownerIdx)) {
      updatedRankings.add(ownerIdx);
      ownerJustFinished = true;
      events.add(
        PlayerFinishedEvent(
          playerIndex: ownerIdx,
          rank: updatedRankings.length,
        ),
      );
    }

    final interimState = state.copyWith(
      tokens: List<LudoToken>.unmodifiable(updatedTokens),
      statsByPlayer: List<PlayerStats>.unmodifiable(updatedStats),
      rankings: List<int>.unmodifiable(updatedRankings),
    );

    // Team 2v2 victory check: team wins only when BOTH partners finish!
    if (mode.isTeamMode) {
      final activeTeamId = state.players[pIdx].teamId!;
      if (interimState.isTeamFinished(activeTeamId)) {
        final winners = [
          for (var i = 0; i < state.players.length; i++)
            if (state.players[i].teamId == activeTeamId) i,
        ];
        // Put the first finisher of the winning team at rank #1.
        winners.sort((a, b) {
          final ra = updatedRankings.indexOf(a);
          final rb = updatedRankings.indexOf(b);
          if (ra != -1 && rb != -1) return ra.compareTo(rb);
          return a.compareTo(b);
        });

        final losers = [
          for (var i = 0; i < state.players.length; i++)
            if (state.players[i].teamId != activeTeamId) i,
        ]..sort((a, b) {
            final finCmp = interimState
                .finishedCountForPlayer(b)
                .compareTo(interimState.finishedCountForPlayer(a));
            if (finCmp != 0) return finCmp;
            return interimState
                .totalProgressForPlayer(b)
                .compareTo(interimState.totalProgressForPlayer(a));
          });

        final finalRankings = List<int>.unmodifiable([...winners, ...losers]);
        events.add(
          GameOverEvent(
            winnerIndex: finalRankings.first,
            rankings: finalRankings,
            winningTeamId: activeTeamId,
          ),
        );

        return interimState.copyWith(
          phase: TurnPhase.gameOver,
          rankings: finalRankings,
          winningTeamId: activeTeamId,
          consecutiveSixes: 0,
          lastEvents: List<GameEvent>.unmodifiable(events),
        );
      }
    } else {
      // Standard FFA victory check.
      final remainingUnfinished = [
        for (var i = 0; i < state.players.length; i++)
          if (!updatedRankings.contains(i)) i,
      ];

      final matchEnded = (ownerJustFinished && mode.endOnFirstWinner) ||
          remainingUnfinished.length <= 1;

      if (matchEnded) {
        remainingUnfinished.sort((a, b) {
          final finCmp = interimState
              .finishedCountForPlayer(b)
              .compareTo(interimState.finishedCountForPlayer(a));
          if (finCmp != 0) return finCmp;
          final progCmp = interimState
              .totalProgressForPlayer(b)
              .compareTo(interimState.totalProgressForPlayer(a));
          if (progCmp != 0) return progCmp;
          final capCmp = updatedStats[b]
              .capturesMade
              .compareTo(updatedStats[a].capturesMade);
          if (capCmp != 0) return capCmp;
          return a.compareTo(b);
        });

        final finalRankings = List<int>.unmodifiable([
          ...updatedRankings,
          ...remainingUnfinished,
        ]);
        events.add(
          GameOverEvent(
            winnerIndex: finalRankings.first,
            rankings: finalRankings,
          ),
        );

        return interimState.copyWith(
          phase: TurnPhase.gameOver,
          rankings: finalRankings,
          consecutiveSixes: 0,
          lastEvents: List<GameEvent>.unmodifiable(events),
        );
      }
    }

    // Determine bonus turn (in Team Mode, a player who just finished their own
    // last token STILL gets their bonus roll on partner's tokens!).
    ExtraTurnReason? extraTurnReason;
    final canReceiveBonus = mode.isTeamMode || !ownerJustFinished;
    if (canReceiveBonus) {
      if (move.isCapture && mode.bonusTurnOnCapture) {
        extraTurnReason = ExtraTurnReason.capture;
      } else if (move.reachesHome && mode.bonusTurnOnFinish) {
        extraTurnReason = ExtraTurnReason.tokenFinished;
      } else if (move.diceValue == 6) {
        extraTurnReason = ExtraTurnReason.rolledSix;
      }
    }

    if (extraTurnReason != null) {
      events.add(
        ExtraTurnGrantedEvent(playerIndex: pIdx, reason: extraTurnReason),
      );
      return interimState.copyWith(
        phase: TurnPhase.waitingForRoll,
        lastEvents: List<GameEvent>.unmodifiable(events),
      );
    }

    final nextPlayer =
        _nextActivePlayerIndex(interimState, pIdx, updatedRankings);
    return interimState.copyWith(
      activePlayerIndex: nextPlayer,
      phase: TurnPhase.waitingForRoll,
      consecutiveSixes: 0,
      turnNumber: state.turnNumber + 1,
      lastEvents: List<GameEvent>.unmodifiable(events),
    );
  }

  int _nextActivePlayerIndex(
    GameState state,
    int currentIndex,
    List<int> finishedRankings,
  ) {
    final total = state.players.length;
    if (state.modeConfig.isTeamMode) {
      // In Team 2v2, ALL 4 seats stay active in rotation until a team finishes
      // (a finished player plays their partner's remaining tokens!).
      return (currentIndex + 1) % total;
    }
    for (var offset = 1; offset <= total; offset++) {
      final candidate = (currentIndex + offset) % total;
      if (!finishedRankings.contains(candidate)) {
        return candidate;
      }
    }
    return currentIndex;
  }
}
