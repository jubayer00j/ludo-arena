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
/// tokens, path preview dots, last-move highlight, spinning capture returns,
/// and responsive tap hit-testing.
class LudoFlameGame extends FlameGame with TapCallbacks {
  LudoFlameGame({
    required GameState initialState,
    this.onTokenTapped,
    this.onPreviewTargetTapped,
  }) : _state = initialState;

  GameState _state;
  Set<String> _movableTokenIds = const {};
  GameMove? _selectedPreviewMove;
  final void Function(String tokenId)? onTokenTapped;
  final VoidCallback? onPreviewTargetTapped;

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
    // Minimal 6px bezel margin so the board fills the full phone width.
    final boardSide = math.max(120.0, minSide - 8.0);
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

  /// Synchronizes visual state without animating.
  void syncState(GameState state, {Set<String> movableTokenIds = const {}}) {
    _state = state;
    _movableTokenIds = movableTokenIds;
    if (!_isLoaded) return;

    _boardComponent?.activeSlotIndex = state.activePlayer.slotIndex;
    _boardComponent?.activeSlotIndices =
        state.players.map((p) => p.slotIndex).toSet();

    for (final entry in _tokenComponents.entries) {
      entry.value.isMovable = movableTokenIds.contains(entry.key);
      if (!entry.value.isMovable) {
        entry.value.isSelected = false;
      }
    }
    if (_selectedPreviewMove != null &&
        !movableTokenIds.contains(_selectedPreviewMove!.tokenId)) {
      setSelectedPreview(null);
    }
    _layoutTokensImmediately();
  }

  /// Displays path preview dots and a pulsing destination ring for [move].
  void setSelectedPreview(GameMove? move) {
    _selectedPreviewMove = move;
    for (final entry in _tokenComponents.entries) {
      entry.value.isSelected = move != null && entry.key == move.tokenId;
    }
    if (!_isLoaded || _boardComponent == null) return;
    if (move == null) {
      _boardComponent!
        ..previewPathCoords = const []
        ..previewColor = null
        ..previewIsCapture = false;
      return;
    }

    final board = _state.boardConfig;
    final token = _state.tokenById(move.tokenId);
    final player = _state.players[move.playerIndex];
    final coords = move.stepPath
        .map((p) => board.coordFor(token.slotIndex, token.localIndex, p))
        .toList(growable: false);

    _boardComponent!
      ..previewPathCoords = coords
      ..previewColor = Color(player.color.primaryHex)
      ..previewIsCapture = move.isCapture;
  }

  void setMovableTokens(Set<String> movableTokenIds) {
    _movableTokenIds = movableTokenIds;
    for (final entry in _tokenComponents.entries) {
      entry.value.isMovable = movableTokenIds.contains(entry.key);
      if (!entry.value.isMovable) {
        entry.value.isSelected = false;
      }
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
    final moverColor = Color(nextState.players[move.playerIndex].color.primaryHex);

    setSelectedPreview(null);
    setMovableTokens(const {});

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
        stepDuration: move.isEntryFromYard ? 0.21 : 0.125,
        jumpHeight: _geometry.cellSize * 0.52,
        onStepLanded: onHop,
      );
    }

    // Highlight last move cells on board.
    _boardComponent
      ?..lastMoveFrom = tokenBefore.coord(board)
      ..lastMoveTo = tokenAfter.coord(board)
      ..lastMoveColor = moverColor;

    // Captured tokens spin and fly back to their yard with an impact shockwave.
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
    _boardComponent?.activeSlotIndex = nextState.activePlayer.slotIndex;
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
    if (_movableTokenIds.isEmpty) return;
    final tapPos = event.localPosition;

    // 1) Check if user tapped the highlighted destination cell of the currently previewed token!
    if (_selectedPreviewMove != null && onPreviewTargetTapped != null) {
      final move = _selectedPreviewMove!;
      final token = _state.tokenById(move.tokenId);
      final destCoord = _state.boardConfig.coordFor(
        token.slotIndex,
        token.localIndex,
        move.toProgress,
      );
      final destPos = _geometry.centerOf(destCoord);
      if (destPos.distanceTo(tapPos) <= _geometry.cellSize * 0.95) {
        onPreviewTargetTapped!();
        return;
      }
    }

    if (onTokenTapped == null) return;

    // 2) Hit-test movable tokens (account for pin head sitting slightly above cell center).
    final maxHitDist = _geometry.cellSize * 1.25;
    String? bestTokenId;
    var bestDist = double.infinity;

    for (final tokenId in _movableTokenIds) {
      final comp = _tokenComponents[tokenId];
      if (comp == null) continue;
      // Pin visual center is slightly above comp.position.
      final pinVisualCenter =
          Vector2(comp.position.x, comp.position.y - _geometry.cellSize * 0.18);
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
