import 'dart:math' as math;

import '../models/game_move.dart';
import '../models/game_state.dart';

/// Strategic AI move selector — always plays at maximum tactical strength.
///
/// Pure Dart and board-config agnostic: adapts automatically to Classic,
/// Quick, Team 2v2 (teammate-aware), and 5–6 player boards without ever
/// influencing dice rolls.
class LudoAi {
  const LudoAi();

  /// Selects the strongest tactical move from [legalMoves].
  GameMove chooseMove({
    required GameState state,
    required List<GameMove> legalMoves,
  }) {
    if (legalMoves.isEmpty) {
      throw ArgumentError('legalMoves must not be empty');
    }
    if (legalMoves.length == 1) return legalMoves.first;

    GameMove best = legalMoves.first;
    var bestScore = double.negativeInfinity;

    for (final move in legalMoves) {
      final score = _scoreMove(state, move);
      if (score > bestScore) {
        bestScore = score;
        best = move;
      }
    }
    return best;
  }

  double _scoreMove(GameState state, GameMove move) {
    final board = state.boardConfig;
    final token = state.tokenById(move.tokenId);
    final slot = board.slot(token.slotIndex);
    final ownerIdx = move.tokenOwnerIndex;
    final finishProg = slot.finishProgress;

    var score = 0.0;

    // 1) Reaching home (and immediate individual or team match victory).
    if (move.reachesHome) {
      final finishedNow = state.finishedCountForPlayer(ownerIdx) + 1;
      if (finishedNow >= state.modeConfig.tokensToWin) {
        if (!state.modeConfig.isTeamMode) {
          return 10000.0; // Instant FFA win!
        }
        final partner = state.partnerIndexOf(ownerIdx);
        if (partner == null || state.hasPlayerFinishedOwnTokens(partner)) {
          return 10000.0; // Instant Team 2v2 win!
        }
        score += 260.0; // Finish own tokens to help partner!
      } else {
        score += 175.0;
      }
    }

    // 2) Capturing opponent tokens (weighted heavily by victim progress lost).
    if (move.isCapture) {
      var captureBonus = 0.0;
      for (final victimId in move.capturedTokenIds) {
        final victim = state.tokenById(victimId);
        final victimProgress = math.max(0, victim.progress);
        captureBonus += 130.0 + victimProgress * 1.45;
      }
      score += captureBonus;
    }

    // 3) Entering the permanently safe private home column.
    if (move.entersHomeColumn) {
      score += 92.0;
    }

    // 4) Deploying a token from yard on rolling 6.
    if (move.isEntryFromYard) {
      final activeOnBoard = state
          .tokensForPlayer(ownerIdx)
          .where((t) => !t.isInYard && !t.isFinished(board))
          .length;
      score += activeOnBoard == 0
          ? 110.0
          : (activeOnBoard == 1 ? 74.0 : 48.0);
    }

    // 5) Threat & safety analysis (ignoring friendly teammates in Team 2v2!).
    final fromTrack = token.trackIndex(board);
    final toTrack = board.trackIndexFor(token.slotIndex, move.toProgress);
    final wasSafe = token.isSafe(board);

    final threatsBefore = (!wasSafe && fromTrack != null)
        ? _countIncomingThreats(state, fromTrack, ownerIdx)
        : 0;
    final threatsAfter = (!move.landsOnSafeCell && toTrack != null)
        ? _countIncomingThreats(state, toTrack, ownerIdx)
        : 0;

    // Escaping danger is huge, especially for high-progress tokens.
    if (threatsBefore > 0 && threatsAfter == 0) {
      score += threatsBefore * 32.0 + math.max(0, token.progress) * 0.85;
    } else if (threatsBefore > threatsAfter) {
      score += (threatsBefore - threatsAfter) * 20.0;
    }

    // Leaving a safe square when exposed at destination is risky.
    if (wasSafe && !move.isEntryFromYard && threatsAfter > 0) {
      score -= 24.0;
    }

    // Penalty for stepping into an opponent's 1..6 strike zone on a non-safe cell.
    if (threatsAfter > 0 && !move.landsOnSafeCell) {
      score -= threatsAfter * (24.0 + move.toProgress * 0.78);
    }

    // Shelter bonus for landing on a star/start safe cell.
    if (move.landsOnSafeCell && !move.isEntryFromYard && !move.reachesHome) {
      if (toTrack != null && board.isSafeTrackIndex(toTrack)) {
        score += 46.0;
      }
    }

    // 6) Tactical stalking: positioning 1..5 steps behind vulnerable enemy tokens.
    if (toTrack != null) {
      final targetsAhead = _countVulnerableTargetsAhead(state, toTrack, ownerIdx);
      score += targetsAhead * 15.0;
    }

    // 7) Racing progress incentive (push advanced tokens home).
    if (!move.isEntryFromYard) {
      score += (move.toProgress / finishProg) * 34.0;
      if (move.toProgress > slot.stepsBeforeHomeColumn && !move.reachesHome) {
        score += 14.0;
      }
    }

    // 8) Avoid clumping own tokens unnecessarily on non-safe cells.
    if (toTrack != null && !board.isSafeTrackIndex(toTrack)) {
      final ownOnTarget = state
          .tokensAtTrackIndex(toTrack)
          .where((t) => t.playerIndex == ownerIdx)
          .length;
      if (ownOnTarget > 0) {
        score -= 12.0;
      }
    }

    return score;
  }

  bool _isHostile(GameState state, int myOwnerIdx, int otherIdx) {
    if (myOwnerIdx == otherIdx) return false;
    if (state.modeConfig.isTeamMode &&
        state.players[myOwnerIdx].isTeammateOf(state.players[otherIdx])) {
      return false;
    }
    return true;
  }

  int _countIncomingThreats(
    GameState state,
    int trackIndex,
    int myOwnerIdx,
  ) {
    final board = state.boardConfig;
    final trackLen = board.mainTrackLength;
    var threats = 0;

    for (final other in state.tokens) {
      if (!_isHostile(state, myOwnerIdx, other.playerIndex)) continue;
      final otherTrack = other.trackIndex(board);
      if (otherTrack == null) continue;

      final distance = (trackIndex - otherTrack + trackLen) % trackLen;
      if (distance >= 1 && distance <= 6) {
        final otherSlot = board.slot(other.slotIndex);
        if (other.progress + distance <= otherSlot.stepsBeforeHomeColumn) {
          threats++;
        }
      }
    }
    return threats;
  }

  int _countVulnerableTargetsAhead(
    GameState state,
    int trackIndex,
    int myOwnerIdx,
  ) {
    final board = state.boardConfig;
    final trackLen = board.mainTrackLength;
    var targets = 0;

    for (final other in state.tokens) {
      if (!_isHostile(state, myOwnerIdx, other.playerIndex)) continue;
      if (other.isSafe(board)) continue;
      final otherTrack = other.trackIndex(board);
      if (otherTrack == null) continue;

      final distance = (otherTrack - trackIndex + trackLen) % trackLen;
      if (distance >= 1 && distance <= 5) {
        targets++;
      }
    }
    return targets;
  }
}
