import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../engine/engine.dart';
import '../theme/arena_theme.dart';
import 'components/effect_components.dart';
import 'components/token_component.dart';

/// Flame game hosting the luxury 10x10 Snakes & Ladders board, procedural
/// wooden-gold ladders, colorful curved snakes, and map-pin player tokens.
class SnakesLaddersFlameGame extends FlameGame {
  SnakesLaddersFlameGame({required SnakesLaddersState initialState})
      : _state = initialState;

  SnakesLaddersState _state;
  late _SnakesBoardGeometry _geometry;
  _SnakesBoardComponent? _boardComponent;
  final List<TokenComponent> _tokens = [];
  bool _isLoaded = false;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _geometry = _computeGeometry(size);

    _boardComponent = _SnakesBoardComponent(
      board: _state.board,
      geometry: _geometry,
    );
    add(_boardComponent!);

    for (var i = 0; i < _state.players.length; i++) {
      final player = _state.players[i];
      final comp = TokenComponent(
        tokenId: 'sl_$i',
        palette: player.color,
        cellSize: _geometry.cellSize * 0.84,
      );
      _tokens.add(comp);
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
    for (final comp in _tokens) {
      comp.updateCellSize(_geometry.cellSize * 0.84);
    }
    _layoutTokensImmediately();
  }

  _SnakesBoardGeometry _computeGeometry(Vector2 viewport) {
    final minSide = math.min(viewport.x, viewport.y);
    final boardSide = math.max(140.0, minSide - 10.0);
    final origin = Vector2(
      (viewport.x - boardSide) / 2,
      (viewport.y - boardSide) / 2,
    );
    return _SnakesBoardGeometry(
      gridSize: _state.board.gridSize,
      origin: origin,
      boardSide: boardSide,
    );
  }

  /// Animates cell-by-cell hops, followed by ladder climb or wavy snake slide!
  Future<void> playOutcomeAnimation({
    required SnakesRollOutcome outcome,
    required SnakesLaddersState nextState,
    VoidCallback? onHop,
    VoidCallback? onLadderClimb,
    VoidCallback? onSnakeBite,
  }) async {
    if (!_isLoaded) {
      _state = nextState;
      return;
    }

    final comp = _tokens[outcome.playerIndex];
    final board = nextState.board;
    final playerColor = Color(nextState.players[outcome.playerIndex].color.primaryHex);

    if (outcome.stepPath.isNotEmpty) {
      final hopPoints = outcome.stepPath
          .map((sq) => _geometry.centerOf(board.coordForSquare(sq)))
          .toList(growable: false);

      await comp.animateAlong(
        hopPoints,
        stepDuration: 0.13,
        jumpHeight: _geometry.cellSize * 0.48,
        onStepLanded: onHop,
      );
    }

    if (outcome.climbedLadder) {
      onLadderClimb?.call();
      final topPos =
          _geometry.centerOf(board.coordForSquare(outcome.finalSquare));
      add(
        BurstEffectComponent(
          origin: comp.position.clone(),
          accentColor: ArenaColors.goldLight,
          sparkCount: 18,
          duration: 0.55,
          maxRadius: _geometry.cellSize * 1.15,
        ),
      );
      await comp.animateAlong(
        [topPos],
        stepDuration: 0.45,
        jumpHeight: _geometry.cellSize * 0.35,
      );
      add(
        BurstEffectComponent(
          origin: topPos,
          accentColor: ArenaColors.goldLight,
          sparkCount: 22,
          duration: 0.65,
          maxRadius: _geometry.cellSize * 1.35,
        ),
      );
    } else if (outcome.bittenBySnake) {
      onSnakeBite?.call();
      final tailPos =
          _geometry.centerOf(board.coordForSquare(outcome.finalSquare));
      add(
        BurstEffectComponent(
          origin: comp.position.clone(),
          accentColor: ArenaColors.danger,
          sparkCount: 20,
          duration: 0.60,
          maxRadius: _geometry.cellSize * 1.30,
        ),
      );
      await comp.animateCaptureReturn(tailPos, duration: 0.52);
    }

    _boardComponent
      ?..lastMoveSquare = outcome.finalSquare > 0 ? outcome.finalSquare : null
      ..lastMoveColor = playerColor;

    _state = nextState;
    _layoutTokensImmediately();
  }

  void playWinCelebration() {
    if (!_isLoaded) return;
    add(WinConfettiComponent(areaSize: size.clone()));
  }

  void _layoutTokensImmediately() {
    final groups = <int, List<int>>{};
    for (var i = 0; i < _state.positions.length; i++) {
      final sq = _state.positions[i];
      groups.putIfAbsent(sq, () => []).add(i);
    }

    for (final entry in groups.entries) {
      final sq = entry.key;
      final base = _geometry.centerOf(_state.board.coordForSquare(sq));
      final list = entry.value;
      final scale = list.length <= 1
          ? 0.96
          : (list.length == 2 ? 0.74 : 0.62);
      for (var i = 0; i < list.length; i++) {
        final pIdx = list[i];
        final offset = _stackOffset(i, list.length);
        _tokens[pIdx].snapTo(base + offset, scale: scale);
      }
    }
  }

  Vector2 _stackOffset(int idx, int count) {
    if (count <= 1) return Vector2.zero();
    final cs = _geometry.cellSize;
    if (count == 2) {
      return idx == 0 ? Vector2(-cs * 0.22, 0) : Vector2(cs * 0.22, 0);
    }
    if (count == 3) {
      return switch (idx % 3) {
        0 => Vector2(-cs * 0.25, cs * 0.10),
        1 => Vector2(0, -cs * 0.16),
        _ => Vector2(cs * 0.25, cs * 0.10),
      };
    }
    return switch (idx % 4) {
      0 => Vector2(-cs * 0.22, -cs * 0.18),
      1 => Vector2(cs * 0.22, -cs * 0.18),
      2 => Vector2(-cs * 0.22, cs * 0.18),
      _ => Vector2(cs * 0.22, cs * 0.18),
    };
  }
}

class _SnakesBoardGeometry {
  _SnakesBoardGeometry({
    required this.gridSize,
    required this.origin,
    required this.boardSide,
  });

  final int gridSize;
  final Vector2 origin;
  final double boardSide;

  double get cellSize => boardSide / gridSize;

  Vector2 centerOf(GridCoord coord) => Vector2(
        origin.x + (coord.x + 0.5) * cellSize,
        origin.y + (coord.y + 0.5) * cellSize,
      );

  Rect cellRect(int col, int row) => Rect.fromLTWH(
        origin.x + col * cellSize,
        origin.y + row * cellSize,
        cellSize,
        cellSize,
      );
}

class _SnakesBoardComponent extends Component {
  _SnakesBoardComponent({
    required this.board,
    required this.geometry,
  });

  final SnakesLaddersBoardConfig board;
  _SnakesBoardGeometry geometry;
  int? lastMoveSquare;
  Color? lastMoveColor;

  static const _snakePalettes = [
    (Color(0xFF1F9D55), Color(0xFF0E5A2F), Color(0xFF8EF0B5)),
    (Color(0xFFD62828), Color(0xFF7D1111), Color(0xFFFF9B9B)),
    (Color(0xFF7B2CBF), Color(0xFF42146E), Color(0xFFD5A6FF)),
    (Color(0xFFE07A16), Color(0xFF8A4306), Color(0xFFFFCF8A)),
  ];

  @override
  void render(Canvas canvas) {
    final g = geometry;
    final boardRect = Rect.fromLTWH(
      g.origin.x,
      g.origin.y,
      g.boardSide,
      g.boardSide,
    );

    // Luxury metallic navy + gold bezel matching Ludo Arena's logo crest.
    final outerRect = boardRect.inflate(4.5);
    final outerRRect =
        RRect.fromRectAndRadius(outerRect, const Radius.circular(13));
    canvas.drawRRect(
      outerRRect.shift(const Offset(0, 3)),
      Paint()..color = const Color(0x80030812),
    );
    canvas.drawRRect(outerRRect, Paint()..color = ArenaColors.navyDeep);
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ArenaColors.goldLight,
            ArenaColors.gold,
            ArenaColors.goldDark,
            ArenaColors.goldLight,
          ],
        ).createShader(outerRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(8)),
    );

    // 1) Draw 10x10 alternating numbered grid cells.
    final cellStroke = Paint()
      ..color = const Color(0xFFB8C4D4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    for (var row = 0; row < board.gridSize; row++) {
      for (var col = 0; col < board.gridSize; col++) {
        final sq = board.squareAtCell(col, row);
        final rect = g.cellRect(col, row);
        final isAlt = (row + col).isEven;

        Color bg;
        if (sq == 100) {
          bg = const Color(0xFFFFEEB0);
        } else if (sq == 1) {
          bg = const Color(0xFFDCEEFF);
        } else if (board.ladders.containsKey(sq)) {
          bg = const Color(0xFFE1F6E8);
        } else if (board.snakes.containsKey(sq)) {
          bg = const Color(0xFFFDE5E5);
        } else {
          bg = isAlt ? const Color(0xFFFAF7F0) : const Color(0xFFECE6D8);
        }

        canvas.drawRect(rect, Paint()..color = bg);
        canvas.drawRect(rect, cellStroke);

        // Square number label at top-left of cell.
        final tp = TextPainter(
          text: TextSpan(
            text: '$sq',
            style: TextStyle(
              color: sq == 100
                  ? ArenaColors.goldDark
                  : ArenaColors.navyBg.withValues(alpha: 0.72),
              fontSize: g.cellSize * 0.28,
              fontWeight: sq == 100 ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(rect.left + 2.5, rect.top + 1.5));

        if (sq == 100) {
          _drawCrownStar(canvas, rect.center, g.cellSize * 0.26);
        }
      }
    }

    // 2) Draw Ladders (wooden-gold parallel rails + rungs).
    for (final entry in board.ladders.entries) {
      final from = g.centerOf(board.coordForSquare(entry.key));
      final to = g.centerOf(board.coordForSquare(entry.value));
      _drawLadder(canvas, Offset(from.x, from.y), Offset(to.x, to.y), g.cellSize);
    }

    // 3) Draw Snakes (wavy striped bodies + head with eyes).
    var sIdx = 0;
    for (final entry in board.snakes.entries) {
      final head = g.centerOf(board.coordForSquare(entry.key));
      final tail = g.centerOf(board.coordForSquare(entry.value));
      final palette = _snakePalettes[sIdx % _snakePalettes.length];
      _drawSnake(
        canvas,
        Offset(head.x, head.y),
        Offset(tail.x, tail.y),
        g.cellSize,
        palette,
        sIdx.isEven ? 1.0 : -1.0,
      );
      sIdx++;
    }

    // 4) Last move highlight ring.
    if (lastMoveSquare != null) {
      final c = g.centerOf(board.coordForSquare(lastMoveSquare!));
      final rect = Rect.fromCenter(
        center: Offset(c.x, c.y),
        width: g.cellSize * 0.90,
        height: g.cellSize * 0.90,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()
          ..color = (lastMoveColor ?? ArenaColors.gold).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    canvas.restore();
  }

  void _drawLadder(Canvas canvas, Offset a, Offset b, double cellSize) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 1) return;

    final nx = -dy / dist;
    final ny = dx / dist;
    final halfW = cellSize * 0.21;

    final a1 = Offset(a.dx + nx * halfW, a.dy + ny * halfW);
    final a2 = Offset(a.dx - nx * halfW, a.dy - ny * halfW);
    final b1 = Offset(b.dx + nx * halfW, b.dy + ny * halfW);
    final b2 = Offset(b.dx - nx * halfW, b.dy - ny * halfW);

    // Drop shadow.
    final shadowPaint = Paint()
      ..color = const Color(0x38050C18)
      ..strokeWidth = cellSize * 0.13
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a1.translate(1.5, 2), b1.translate(1.5, 2), shadowPaint);
    canvas.drawLine(a2.translate(1.5, 2), b2.translate(1.5, 2), shadowPaint);

    // Rungs.
    final rungCount = math.max(3, (dist / (cellSize * 0.52)).round());
    final rungPaint = Paint()
      ..color = const Color(0xFFC58B2B)
      ..strokeWidth = cellSize * 0.09
      ..strokeCap = StrokeCap.round;
    final rungHi = Paint()
      ..color = ArenaColors.goldLight
      ..strokeWidth = cellSize * 0.04
      ..strokeCap = StrokeCap.round;

    for (var i = 1; i < rungCount; i++) {
      final t = i / rungCount;
      final p1 = Offset.lerp(a1, b1, t)!;
      final p2 = Offset.lerp(a2, b2, t)!;
      canvas.drawLine(p1, p2, rungPaint);
      canvas.drawLine(p1, p2, rungHi);
    }

    // Side rails.
    final railOutline = Paint()
      ..color = const Color(0xFF754C12)
      ..strokeWidth = cellSize * 0.13
      ..strokeCap = StrokeCap.round;
    final railMain = Paint()
      ..color = const Color(0xFFE6B54C)
      ..strokeWidth = cellSize * 0.08
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(a1, b1, railOutline);
    canvas.drawLine(a2, b2, railOutline);
    canvas.drawLine(a1, b1, railMain);
    canvas.drawLine(a2, b2, railMain);
  }

  void _drawSnake(
    Canvas canvas,
    Offset head,
    Offset tail,
    double cellSize,
    (Color, Color, Color) palette,
    double bendDir,
  ) {
    final dx = tail.dx - head.dx;
    final dy = tail.dy - head.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 1) return;

    final nx = -dy / dist;
    final ny = dx / dist;
    final amp = math.min(cellSize * 0.65, dist * 0.16) * bendDir;

    // Sample smooth S-curve along head -> tail.
    const segments = 24;
    final path = Path();
    for (var i = 0; i <= segments; i++) {
      final t = i / segments;
      final wave = math.sin(t * math.pi * 2.5) * amp * math.sin(t * math.pi);
      final x = head.dx + dx * t + nx * wave;
      final y = head.dy + dy * t + ny * wave;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final (mainColor, darkColor, stripeColor) = palette;

    // Soft shadow under snake.
    canvas.drawPath(
      path.shift(const Offset(1.5, 2.2)),
      Paint()
        ..color = const Color(0x38050C18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cellSize * 0.28
        ..strokeCap = StrokeCap.round,
    );

    // Outer dark contour.
    canvas.drawPath(
      path,
      Paint()
        ..color = darkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = cellSize * 0.27
        ..strokeCap = StrokeCap.round,
    );

    // Main vibrant snake body.
    canvas.drawPath(
      path,
      Paint()
        ..color = mainColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = cellSize * 0.20
        ..strokeCap = StrokeCap.round,
    );

    // Decorative highlight spots along spine.
    for (var i = 2; i < segments - 1; i += 3) {
      final t = i / segments;
      final wave = math.sin(t * math.pi * 2.5) * amp * math.sin(t * math.pi);
      final pt = Offset(head.dx + dx * t + nx * wave, head.dy + dy * t + ny * wave);
      canvas.drawCircle(
        pt,
        cellSize * 0.055 * (1 - t * 0.45),
        Paint()..color = stripeColor.withValues(alpha: 0.85),
      );
    }

    // Stylized snake head with eyes & cute forked red tongue.
    final headAngle = math.atan2(-dy, -dx);
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(headAngle);

    final tongueLen = cellSize * 0.28;
    final tonguePaint = Paint()
      ..color = const Color(0xFFE63946)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cellSize * 0.14, 0),
      Offset(cellSize * 0.14 + tongueLen, 0),
      tonguePaint,
    );
    canvas.drawLine(
      Offset(cellSize * 0.14 + tongueLen, 0),
      Offset(cellSize * 0.14 + tongueLen + 3.5, -3.0),
      tonguePaint,
    );
    canvas.drawLine(
      Offset(cellSize * 0.14 + tongueLen, 0),
      Offset(cellSize * 0.14 + tongueLen + 3.5, 3.0),
      tonguePaint,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: cellSize * 0.42,
        height: cellSize * 0.32,
      ),
      Paint()..color = mainColor,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: cellSize * 0.42,
        height: cellSize * 0.32,
      ),
      Paint()
        ..color = darkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    // Crisp eyes.
    final eyePaint = Paint()..color = const Color(0xFFFFFFFF);
    final pupilPaint = Paint()..color = ArenaColors.navyDeep;
    canvas.drawCircle(Offset(cellSize * 0.06, -cellSize * 0.08), cellSize * 0.055, eyePaint);
    canvas.drawCircle(Offset(cellSize * 0.06, cellSize * 0.08), cellSize * 0.055, eyePaint);
    canvas.drawCircle(Offset(cellSize * 0.08, -cellSize * 0.08), cellSize * 0.028, pupilPaint);
    canvas.drawCircle(Offset(cellSize * 0.08, cellSize * 0.08), cellSize * 0.028, pupilPaint);
    canvas.restore();
  }

  void _drawCrownStar(Canvas canvas, Offset center, double radius) {
    final path = Path();
    const pts = 5;
    for (var i = 0; i < pts * 2; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final a = (math.pi / pts) * i - math.pi / 2;
      final x = center.dx + r * math.cos(a);
      final y = center.dy + r * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = ArenaColors.gold);
    canvas.drawPath(
      path,
      Paint()
        ..color = ArenaColors.goldDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }
}
