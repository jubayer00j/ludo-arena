import 'dart:math' as math;

import '../models/game_move.dart';
import '../models/game_state.dart';
import '../models/player.dart';

/// Strategic AI move selector with 3 distinct difficulty tiers (Easy / Medium / Hard).
///
/// Pure Dart and board-config agnostic: automatically adapts to 4-player,
/// 5-6 player, Classic, and Quick modes without hardcoded track lengths.
class LudoAi {
  LudoAi({math.Random? random}) : _random = random ?? math.Random.secure();

  final math.Random _random;

  /// Selects a move from [legalMoves] for the active bot player.
  GameMove chooseMove({
    required GameState state,
    required List<GameMove> legalMoves,
    required PlayerType difficulty,
  }) {
    if (legalMoves.isEmpty) {
      throw ArgumentError('legalMoves must not be empty');
    }
    if (legalMoves.length == 1) return legalMoves.first;

    return switch (difficulty) {
      PlayerType.botEasy => _chooseEasy(state, legalMoves),
      PlayerType.botMedium => _chooseMedium(state, legalMoves),
      PlayerType.botHard => _chooseHard(state, legalMoves),
      PlayerType.human => legalMoves.first,
    };
  }

  GameMove _chooseEasy(GameState state, List<GameMove> moves) {
    // Easy bots notice immediate home finishes ~65% of the time and otherwise
    // pick casually with broad randomness so beginners enjoy winning.
    for (final move in moves) {
      if (move.reachesHome && _random.nextDouble() < 0.65) {
        return move;
      }
    }
    if (_random.nextDouble() < 0.35) {
      final captures = moves.where((m) => m.isCapture).toList();
      if (captures.isNotEmpty) {
        return captures[_random.nextInt(captures.length)];
      }
    }
    return moves[_random.nextInt(moves.length)];
  }

  GameMove _chooseMedium(GameState state, List<GameMove> moves) {
    GameMove best = moves.first;
    var bestScore = double.negativeInfinity;

    for (final move in moves) {
      final score = _scoreMove(state, move, isHard: false) +
          _random.nextDouble() * 8.0;
      if (score > bestScore) {
        bestScore = score;
        best = move;
      }
    }
    return best;
  }

  GameMove _chooseHard(GameState state, List<GameMove> moves) {
    GameMove best = moves.first;
    var bestScore = double.negativeInfinity;

    for (final move in moves) {
      final score = _scoreMove(state, move, isHard: true);
      if (score > bestScore) {
        bestScore = score;
        best = move;
      }
    }
    return best;
  }

  double _scoreMove(
    GameState state,
    GameMove move, {
    required bool isHard,
  }) {
    final board = state.boardConfig;
    final token = state.tokenById(move.tokenId);
    final slot = board.slot(token.slotIndex);
    final pIdx = move.playerIndex;
    final finishProg = slot.finishProgress;

    var score = 0.0;

    // 1) Reaching home (and immediate match victory).
    if (move.reachesHome) {
      final finishedNow = state.finishedCountForPlayer(pIdx) + 1;
      if (finishedNow >= state.modeConfig.tokensToWin) {
        return 10000.0; // Instant win!
      }
      score += isHard ? 175.0 : 125.0;
    }

    // 2) Capturing opponent tokens (weighted by how much progress the victim loses).
    if (move.isCapture) {
      var captureBonus = 0.0;
      for (final victimId in move.capturedTokenIds) {
        final victim = state.tokenById(victimId);
        final victimProgress = math.max(0, victim.progress);
        captureBonus += isHard
            ? (130.0 + victimProgress * 1.45)
            : (90.0 + victimProgress * 0.7);
      }
      score += captureBonus;
    }

    // 3) Entering the permanently safe private home column.
    if (move.entersHomeColumn) {
      score += isHard ? 92.0 : 65.0;
    }

    // 4) Deploying a token from yard on rolling 6.
    if (move.isEntryFromYard) {
      final activeOnBoard = state
          .tokensForPlayer(pIdx)
          .where((t) => !t.isInYard && !t.isFinished(board))
          .length;
      if (isHard) {
        score += activeOnBoard == 0
            ? 110.0
            : (activeOnBoard == 1 ? 74.0 : 48.0);
      } else {
        score += activeOnBoard == 0 ? 80.0 : 46.0;
      }
    }

    // 5) Threat & safety analysis on the main perimeter track.
    final fromTrack = token.trackIndex(board);
    final toTrack = board.trackIndexFor(token.slotIndex, move.toProgress);
    final wasSafe = token.isSafe(board);

    final threatsBefore = (!wasSafe && fromTrack != null)
        ? _countIncomingThreats(state, fromTrack, pIdx)
        : 0;
    final threatsAfter = (!move.landsOnSafeCell && toTrack != null)
        ? _countIncomingThreats(state, toTrack, pIdx)
        : 0;

    // Escaping danger is huge, especially for high-progress tokens.
    if (threatsBefore > 0 && threatsAfter == 0) {
      final progressWeight = math.max(0, token.progress) * (isHard ? 0.85 : 0.4);
      score += threatsBefore * (isHard ? 32.0 : 20.0) + progressWeight;
    } else if (threatsBefore > threatsAfter) {
      score += (threatsBefore - threatsAfter) * (isHard ? 20.0 : 12.0);
    }

    // Leaving a safe square when exposed at destination is risky.
    if (wasSafe && !move.isEntryFromYard && threatsAfter > 0) {
      score -= isHard ? 24.0 : 14.0;
    }

    // Penalty for stepping into an opponent's 1..6 strike zone on a non-safe cell.
    if (threatsAfter > 0 && !move.landsOnSafeCell) {
      final riskScale = isHard
          ? (24.0 + move.toProgress * 0.78)
          : (15.0 + move.toProgress * 0.35);
      score -= threatsAfter * riskScale;
    }

    // Shelter bonus for landing on a star/start safe cell.
    if (move.landsOnSafeCell && !move.isEntryFromYard && !move.reachesHome) {
      if (toTrack != null && board.isSafeTrackIndex(toTrack)) {
        score += isHard ? 46.0 : 30.0;
      }
    }

    // 6) Hard-mode tactical stalking: positioning 1..5 steps behind a vulnerable
    // opponent token on a non-safe square increases next-turn capture chances.
    if (isHard && toTrack != null) {
      final targetsAhead = _countVulnerableTargetsAhead(state, toTrack, pIdx);
      score += targetsAhead * 15.0;
    }

    // 7) Racing progress incentive (prioritize pushing advanced tokens home).
    if (!move.isEntryFromYard) {
      final normalizedProgress = move.toProgress / finishProg;
      score += normalizedProgress * (isHard ? 34.0 : 24.0);
      // Slight preference to clear home-column tokens quickly if safe.
      if (move.toProgress > slot.stepsBeforeHomeColumn && !move.reachesHome) {
        score += isHard ? 14.0 : 8.0;
      }
    }

    // 8) Avoid clumping own tokens unnecessarily on non-safe cells.
    if (isHard && toTrack != null && !board.isSafeTrackIndex(toTrack)) {
      final ownOnTarget = state
          .tokensAtTrackIndex(toTrack)
          .where((t) => t.playerIndex == pIdx)
          .length;
      if (ownOnTarget > 0) {
        score -= 12.0;
      }
    }

    return score;
  }

  /// Counts how many opponent tokens are 1..6 steps behind [trackIndex] and
  /// capable of reaching [trackIndex] on their next roll.
  int _countIncomingThreats(
    GameState state,
    int trackIndex,
    int myPlayerIndex,
  ) {
    final board = state.boardConfig;
    final trackLen = board.mainTrackLength;
    var threats = 0;

    for (final other in state.tokens) {
      if (other.playerIndex == myPlayerIndex) continue;
      final otherTrack = other.trackIndex(board);
      if (otherTrack == null) continue;

      final distance = (trackIndex - otherTrack + trackLen) % trackLen;
      if (distance >= 1 && distance <= 6) {
        // Ensure opponent does not turn into their private home column before reaching trackIndex.
        final otherSlot = board.slot(other.slotIndex);
        if (other.progress + distance <= otherSlot.stepsBeforeHomeColumn) {
          threats++;
        }
      }
    }
    return threats;
  }

  /// Counts vulnerable (non-safe) opponent tokens 1..5 steps ahead of [trackIndex].
  int _countVulnerableTargetsAhead(
    GameState state,
    int trackIndex,
    int myPlayerIndex,
  ) {
    final board = state.boardConfig;
    final trackLen = board.mainTrackLength;
    var targets = 0;

    for (final other in state.tokens) {
      if (other.playerIndex == myPlayerIndex) continue;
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
