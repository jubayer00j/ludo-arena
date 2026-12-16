import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart';

import '../engine/engine.dart';
import '../theme/arena_theme.dart';
import 'components/board_component.dart';
import 'components/board_geometry.dart';
import 'components/effect_components.dart';
import 'components/token_component.dart';

/// Flame game widget controller hosting the 15x15 Ludo board, animated tokens,
/// capture bursts, win celebration confetti, and responsive tap hit-testing.
class LudoFlameGame extends FlameGame with TapCallbacks {
  LudoFlameGame({
    required GameState initialState,
    this.onTokenTapped,
  }) : _state = initialState;

  GameState _state;
  Set<String> _movableTokenIds = const {};
  final void Function(String tokenId)? onTokenTapped;

  late BoardGeometry _geometry;
  BoardComponent? _boardComponent;
  final Map<String, TokenComponent> _tokenComponents = {};
  bool _isLoaded = false;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _geometry = _computeGeometry(size);

    _boardComponent = BoardComponent(geometry: _geometry)
      ..activeSlotIndices = _state.players.map((p) => p.slotIndex).toSet()
      ..activeSlotIndex = _state.activePlayer.slotIndex;
    add(_boardComponent!);

    final tokenRadius = _geometry.cellSize * 0.39;
    for (final token in _state.tokens) {
      final player = _state.players[token.playerIndex];
      final comp = TokenComponent(
        tokenId: token.id,
        palette: player.color,
        radius: tokenRadius,
      );
      _tokenComponents[token.id] = comp;
      add(comp);
    }

    _isLoaded = true;
    _layoutTokensImmediately();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (!_isLoaded) return;
    _geometry = _computeGeometry(size);
    _boardComponent?.geometry = _geometry;
    final tokenRadius = _geometry.cellSize * 0.39;
    for (final comp in _tokenComponents.values) {
      comp.updateRadius(tokenRadius);
    }
    _layoutTokensImmediately();
  }

  BoardGeometry _computeGeometry(Vector2 viewport) {
    final minSide = math.min(viewport.x, viewport.y);
    final boardSide = math.max(120.0, minSide - 16.0);
    final origin = Vector2(
      (viewport.x - boardSide) / 2,
      (viewport.y - boardSide) / 2,
    );
    return BoardGeometry(
      boardConfig: _state.boardConfig,
      boardOrigin: origin,
      boardSide: boardSide,
    );
  }

  /// Synchronizes visual state without animating (used on init, turn switch, or highlight change).
  void syncState(GameState state, {Set<String> movableTokenIds = const {}}) {
    _state = state;
    _movableTokenIds = movableTokenIds;
    if (!_isLoaded) return;

    _boardComponent?.activeSlotIndex = state.activePlayer.slotIndex;
    _boardComponent?.activeSlotIndices =
        state.players.map((p) => p.slotIndex).toSet();

    for (final entry in _tokenComponents.entries) {
      entry.value.isMovable = movableTokenIds.contains(entry.key);
    }
    _layoutTokensImmediately();
  }

  /// Updates only the movable halo highlights without snapping positions.
  void setMovableTokens(Set<String> movableTokenIds) {
    _movableTokenIds = movableTokenIds;
    for (final entry in _tokenComponents.entries) {
      entry.value.isMovable = movableTokenIds.contains(entry.key);
    }
  }

  /// Plays hop-by-hop token movement, capture shockwave + yard return, and home sparkle.
  Future<void> playMoveAnimation({
    required GameMove move,
    required GameState nextState,
    VoidCallback? onHop,
    VoidCallback? onCapture,
    VoidCallback? onHomeReached,
  }) async {
    if (!_isLoaded) {
      _state = nextState;
      return;
    }

    // Clear highlights during animation.
    setMovableTokens(const {});

    final movingComp = _tokenComponents[move.tokenId];
    final board = nextState.boardConfig;
    final movingTokenAfter = nextState.tokenById(move.tokenId);

    if (movingComp != null) {
      final waypoints = move.stepPath.map((progress) {
        final coord = board.coordFor(
          movingTokenAfter.slotIndex,
          movingTokenAfter.localIndex,
          progress,
        );
        return _geometry.centerOf(coord);
      }).toList(growable: false);

      await movingComp.animateAlong(
        waypoints,
        stepDuration: move.isEntryFromYard ? 0.20 : 0.115,
        jumpHeight: _geometry.cellSize * 0.45,
        onStepLanded: onHop,
      );
    }

    // Handle captured tokens flying back to yard + burst effect!
    if (move.isCapture) {
      onCapture?.call();
      final impactCoord = movingTokenAfter.coord(board);
      final impactPos = _geometry.centerOf(impactCoord);
      final victimFutures = <Future<void>>[];

      for (final victimId in move.capturedTokenIds) {
        final victimComp = _tokenComponents[victimId];
        final victimTokenAfter = nextState.tokenById(victimId);
        if (victimComp != null) {
          add(
            BurstEffectComponent(
              origin: impactPos,
              accentColor: Color(victimComp.palette.primaryHex),
              maxRadius: _geometry.cellSize * 1.4,
            ),
          );
          final yardPos = _geometry.centerOf(victimTokenAfter.coord(board));
          victimFutures.add(
            victimComp.animateAlong(
              [yardPos],
              stepDuration: 0.34,
              jumpHeight: _geometry.cellSize * 1.1,
            ),
          );
        }
      }
      await Future.wait(victimFutures);
    }

    // Sparkle celebration when a token reaches home!
    if (move.reachesHome) {
      onHomeReached?.call();
      final homePos = _geometry.centerOf(movingTokenAfter.coord(board));
      add(
        BurstEffectComponent(
          origin: homePos,
          accentColor: ArenaColors.goldLight,
          sparkCount: 22,
          duration: 0.7,
          maxRadius: _geometry.cellSize * 1.7,
        ),
      );
    }

    _state = nextState;
    _boardComponent?.activeSlotIndex = nextState.activePlayer.slotIndex;
    _layoutTokensImmediately();
  }

  /// Launches gold & jewel confetti across the board upon victory.
  void playWinCelebration() {
    if (!_isLoaded) return;
    add(WinConfettiComponent(areaSize: size.clone()));
  }

  void _layoutTokensImmediately() {
    final board = _state.boardConfig;
    // Group tokens occupying the exact same logical GridCoord so we neatly cluster them.
    final groups = <GridCoord, List<LudoToken>>{};
    for (final token in _state.tokens) {
      final coord = token.coord(board);
      groups.putIfAbsent(coord, () => []).add(token);
    }

    for (final entry in groups.entries) {
      final basePos = _geometry.centerOf(entry.key);
      final list = entry.value;
      final scale = _geometry.stackScale(list.length);
      for (var i = 0; i < list.length; i++) {
        final token = list[i];
        final comp = _tokenComponents[token.id];
        if (comp == null) continue;
        final offset = _geometry.stackOffset(i, list.length);
        comp.snapTo(basePos + offset, scale: scale);
      }
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_movableTokenIds.isEmpty || onTokenTapped == null) return;
    final tapPos = event.localPosition;

    // Generous hit radius (1.15 cells) prioritizing movable tokens nearest the tap.
    final maxHitDist = _geometry.cellSize * 1.15;
    String? bestTokenId;
    var bestDist = double.infinity;

    for (final tokenId in _movableTokenIds) {
      final comp = _tokenComponents[tokenId];
      if (comp == null) continue;
      final dist = comp.position.distanceTo(tapPos);
      if (dist <= maxHitDist && dist < bestDist) {
        bestDist = dist;
        bestTokenId = tokenId;
      }
    }

    if (bestTokenId != null) {
      onTokenTapped!(bestTokenId);
    }
  }
}
