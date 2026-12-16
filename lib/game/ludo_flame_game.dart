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

/// Flame game controller hosting the full-width 15x15 Ludo board, map-pin
/// tokens, simultaneous destination preview dots, strong movable highlights
/// with dimmed non-movable tokens, one-tap immediate movement, and spinning
/// capture return flights.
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

    for (final token in _state.tokens) {
      final player = _state.players[token.playerIndex];
      final comp = TokenComponent(
        tokenId: token.id,
        palette: player.color,
        cellSize: _geometry.cellSize,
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
    for (final comp in _tokenComponents.values) {
      comp.updateCellSize(_geometry.cellSize);
    }
    _layoutTokensImmediately();
  }

  BoardGeometry _computeGeometry(Vector2 viewport) {
    final minSide = math.min(viewport.x, viewport.y);
    final boardSide = math.max(120.0, minSide - 10.0);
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

  /// Synchronizes visual state, highlights movable tokens (dimming non-movable
  /// tokens while [legalMoves] is non-empty), and displays live destination
  /// preview dots for every legal move.
  void syncState(
    GameState state, {
    List<GameMove> legalMoves = const [],
  }) {
    _state = state;
    final movableIds = legalMoves.map((m) => m.tokenId).toSet();
    _movableTokenIds = movableIds;
    if (!_isLoaded) return;

    final controlledOwnerIdx =
        state.controlledTokenOwnerFor(state.activePlayerIndex);
    _boardComponent?.activeSlotIndex =
        state.players[controlledOwnerIdx].slotIndex;
    _boardComponent?.activeSlotIndices =
        state.players.map((p) => p.slotIndex).toSet();

    final selecting = movableIds.isNotEmpty;
    for (final entry in _tokenComponents.entries) {
      final isMovable = movableIds.contains(entry.key);
      entry.value
        ..isMovable = isMovable
        ..isDimmed = selecting && !isMovable;
    }

    _updatePreviews(state, legalMoves);
    _layoutTokensImmediately();
  }

  void _updatePreviews(GameState state, List<GameMove> legalMoves) {
    if (_boardComponent == null) return;
    if (legalMoves.isEmpty) {
      _boardComponent!.previewMoves = const [];
      return;
    }

    final board = state.boardConfig;
    final visuals = <MovePreviewVisual>[];
    for (final move in legalMoves) {
      final token = state.tokenById(move.tokenId);
      final ownerColor = Color(state.players[move.tokenOwnerIndex].color.primaryHex);
      final coords = move.stepPath
          .map((p) => board.coordFor(token.slotIndex, token.localIndex, p))
          .toList(growable: false);
      visuals.add(
        MovePreviewVisual(
          pathCoords: coords,
          color: ownerColor,
          isCapture: move.isCapture,
        ),
      );
    }
    _boardComponent!.previewMoves = visuals;
  }

  void _clearSelectionVisuals() {
    _movableTokenIds = const {};
    _boardComponent?.previewMoves = const [];
    for (final comp in _tokenComponents.values) {
      comp
        ..isMovable = false
        ..isDimmed = false;
    }
  }

  /// Plays cell-by-cell hop animation, spinning capture flight, and home sparkle.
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

    final board = nextState.boardConfig;
    final tokenBefore = _state.tokenById(move.tokenId);
    final tokenAfter = nextState.tokenById(move.tokenId);
    final moverColor =
        Color(nextState.players[move.tokenOwnerIndex].color.primaryHex);

    _clearSelectionVisuals();

    final movingComp = _tokenComponents[move.tokenId];
    if (movingComp != null) {
      final waypoints = move.stepPath.map((progress) {
        final coord = board.coordFor(
          tokenAfter.slotIndex,
          tokenAfter.localIndex,
          progress,
        );
        return _geometry.centerOf(coord);
      }).toList(growable: false);

      await movingComp.animateAlong(
        waypoints,
        stepDuration: move.isEntryFromYard ? 0.20 : 0.12,
        jumpHeight: _geometry.cellSize * 0.54,
        onStepLanded: onHop,
      );
    }

    _boardComponent
      ?..lastMoveFrom = tokenBefore.coord(board)
      ..lastMoveTo = tokenAfter.coord(board)
      ..lastMoveColor = moverColor;

    if (move.isCapture) {
      onCapture?.call();
      final impactPos = _geometry.centerOf(tokenAfter.coord(board));
      final victimFutures = <Future<void>>[];

      for (final victimId in move.capturedTokenIds) {
        final victimComp = _tokenComponents[victimId];
        final victimAfter = nextState.tokenById(victimId);
        if (victimComp != null) {
          add(
            BurstEffectComponent(
              origin: impactPos,
              accentColor: Color(victimComp.palette.primaryHex),
              sparkCount: 20,
              duration: 0.62,
              maxRadius: _geometry.cellSize * 1.55,
            ),
          );
          final yardPos = _geometry.centerOf(victimAfter.coord(board));
          victimFutures.add(victimComp.animateCaptureReturn(yardPos));
        }
      }
      await Future.wait(victimFutures);
    }

    if (move.reachesHome) {
      onHomeReached?.call();
      final homePos = _geometry.centerOf(tokenAfter.coord(board));
      add(
        BurstEffectComponent(
          origin: homePos,
          accentColor: ArenaColors.goldLight,
          sparkCount: 24,
          duration: 0.72,
          maxRadius: _geometry.cellSize * 1.8,
        ),
      );
    }

    _state = nextState;
    final nextControlledOwner =
        nextState.controlledTokenOwnerFor(nextState.activePlayerIndex);
    _boardComponent?.activeSlotIndex =
        nextState.players[nextControlledOwner].slotIndex;
    _layoutTokensImmediately();
  }

  void playWinCelebration() {
    if (!_isLoaded) return;
    add(WinConfettiComponent(areaSize: size.clone()));
  }

  void _layoutTokensImmediately() {
    final board = _state.boardConfig;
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

    // Generous hit radius centered around each movable pin so one-tap feels instant & effortless.
    final maxHitDist = _geometry.cellSize * 1.32;
    String? bestTokenId;
    var bestDist = double.infinity;

    for (final tokenId in _movableTokenIds) {
      final comp = _tokenComponents[tokenId];
      if (comp == null) continue;
      final pinVisualCenter =
          Vector2(comp.position.x, comp.position.y - _geometry.cellSize * 0.20);
      final dist = math.min(
        comp.position.distanceTo(tapPos),
        pinVisualCenter.distanceTo(tapPos),
      );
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
