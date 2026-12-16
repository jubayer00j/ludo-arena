import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';
import 'board_geometry.dart';

/// Bright, high-contrast 15x15 Ludo board framed in Ludo Arena's navy & gold.
///
/// Features patterned colored home yards, clear home-entry arrows, crisp safe
/// stars, last-move cell highlights, and animated path-preview dots when a
/// human selects a movable token.
class BoardComponent extends Component {
  BoardComponent({required this.geometry});

  BoardGeometry geometry;
  int activeSlotIndex = 0;
  Set<int> activeSlotIndices = const {0, 1, 2, 3};

  // Last-move highlight coordinates.
  GridCoord? lastMoveFrom;
  GridCoord? lastMoveTo;
  Color? lastMoveColor;

  // Path preview dots when a token is selected.
  List<GridCoord> previewPathCoords = const [];
  Color? previewColor;
  bool previewIsCapture = false;

  double _pulseTime = 0;

  final Paint _frameFillPaint = Paint()..color = ArenaColors.navyDeep;
  final Paint _goldBorderPaint = Paint()
    ..color = ArenaColors.gold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final Paint _cellFillPaint = Paint()..color = const Color(0xFFFAF8F2);
  final Paint _cellStrokePaint = Paint()
    ..color = const Color(0xFFAEBCCB)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.85;
  final Paint _starFillPaint = Paint()
    ..color = ArenaColors.gold
    ..style = PaintingStyle.fill;
  final Paint _starStrokePaint = Paint()
    ..color = ArenaColors.goldDark
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15;

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt * 3.8;
  }

  @override
  void render(Canvas canvas) {
    final g = geometry;
    final board = g.boardConfig;
    final boardRect = Rect.fromLTWH(
      g.boardOrigin.x,
      g.boardOrigin.y,
      g.boardSide,
      g.boardSide,
    );

    // Sleek royal navy + brushed gold bezel.
    const bezelPad = 3.5;
    final outerRRect = RRect.fromRectAndRadius(
      boardRect.inflate(bezelPad),
      const Radius.circular(11),
    );
    canvas.drawRRect(outerRRect, _frameFillPaint);
    canvas.drawRRect(outerRRect, _goldBorderPaint);

    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(8)),
    );

    // Crisp bright pearl-white board base.
    canvas.drawRect(boardRect, _cellFillPaint);

    // 1) Main 52-cell perimeter track.
    final startTrackToSlot = <int, BoardSlotConfig>{};
    for (final slot in board.slots) {
      startTrackToSlot[slot.startTrackIndex] = slot;
    }

    for (var i = 0; i < board.mainTrackCoords.length; i++) {
      final coord = board.mainTrackCoords[i];
      final rect = g.cellRect(coord.x.round(), coord.y.round());
      final startSlot = startTrackToSlot[i];

      if (startSlot != null) {
        canvas.drawRect(rect, Paint()..color = Color(startSlot.color.primaryHex));
        canvas.drawRect(rect, _cellStrokePaint);
        _drawStarPath(
          canvas,
          rect.center,
          rect.width * 0.34,
          rect.width * 0.15,
          Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.94),
          null,
        );
      } else {
        canvas.drawRect(rect, _cellFillPaint);
        canvas.drawRect(rect, _cellStrokePaint);
        if (board.isSafeTrackIndex(i)) {
          _drawStarCell(canvas, rect);
        }
      }
    }

    // 2) Directional colored home-entry arrows on the 4 entry-turn cells.
    _drawHomeEntryArrows(canvas, board);

    // 3) Colored home columns + patterned corner yards.
    for (final slot in board.slots) {
      final primary = Color(slot.color.primaryHex);
      final dark = Color(slot.color.darkHex);
      final isOccupiedSeat = activeSlotIndices.contains(slot.slotIndex);
      final isCurrentTurn = slot.slotIndex == activeSlotIndex;

      for (final hc in slot.homeColumnCoords) {
        final rect = g.cellRect(hc.x.round(), hc.y.round());
        canvas.drawRect(
          rect,
          Paint()
            ..color = primary.withValues(alpha: isOccupiedSeat ? 0.95 : 0.42),
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85,
        );
      }

      if (slot.yardOrigin != null) {
        _drawCornerYard(
          canvas,
          slot: slot,
          primary: primary,
          dark: dark,
          isOccupiedSeat: isOccupiedSeat,
          isCurrentTurn: isCurrentTurn,
        );
      }
    }

    // 4) Center 3x3 home finish sanctuary.
    _drawCenterHome(canvas, board);

    // 5) Last-move subtle cell highlight.
    _drawLastMoveHighlight(canvas);

    // 6) Selected token path-preview dots & destination indicator.
    _drawPathPreview(canvas);

    canvas.restore();
  }

  void _drawCornerYard(
    Canvas canvas, {
    required BoardSlotConfig slot,
    required Color primary,
    required Color dark,
    required bool isOccupiedSeat,
    required bool isCurrentTurn,
  }) {
    final g = geometry;
    final origin = slot.yardOrigin!;
    final yardRect = g.spanRect(origin.x, origin.y, 6, 6);

    // Saturated colored yard gradient.
    final yardPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary.withValues(alpha: isOccupiedSeat ? 1.0 : 0.45),
          dark.withValues(alpha: isOccupiedSeat ? 1.0 : 0.45),
        ],
      ).createShader(yardRect);
    canvas.drawRect(yardRect, yardPaint);

    // Subtle geometric diagonal pattern across the colored yard frame.
    canvas.save();
    canvas.clipRect(yardRect);
    final patternPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final step = g.cellSize * 0.75;
    for (var d = -yardRect.height; d < yardRect.width + yardRect.height; d += step) {
      canvas.drawLine(
        Offset(yardRect.left + d, yardRect.top),
        Offset(yardRect.left + d - yardRect.height, yardRect.bottom),
        patternPaint,
      );
      canvas.drawLine(
        Offset(yardRect.left + d, yardRect.top),
        Offset(yardRect.left + d + yardRect.height, yardRect.bottom),
        patternPaint,
      );
    }
    canvas.restore();

    // Crisp bright white inner sanctuary box framed in gold (classic high-contrast look).
    final inset = g.cellSize * 0.85;
    final innerRect = yardRect.deflate(inset);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(g.cellSize * 0.34),
    );
    canvas.drawRRect(
      innerRRect.shift(const Offset(0, 1.5)),
      Paint()..color = const Color(0x33040A14),
    );
    canvas.drawRRect(innerRRect, Paint()..color = const Color(0xFFFDFBF7));
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..color = isCurrentTurn
            ? ArenaColors.gold
            : ArenaColors.gold.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isCurrentTurn ? 2.2 : 1.2,
    );

    // Pulsing gold border around active player's yard.
    if (isCurrentTurn) {
      final pulse = 0.5 + 0.5 * math.sin(_pulseTime);
      canvas.drawRect(
        yardRect.deflate(1.8),
        Paint()
          ..color = ArenaColors.goldLight.withValues(alpha: 0.45 + pulse * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 + pulse * 1.4,
      );
    }

    // 4 crisp colored circular token sockets inside the white sanctuary.
    final socketRadius = g.cellSize * 0.48;
    for (final coord in slot.yardSlotCoords) {
      final center = g.centerOf(coord);
      final offset = Offset(center.x, center.y);
      canvas.drawCircle(
        offset,
        socketRadius,
        Paint()
          ..color = primary.withValues(alpha: isOccupiedSeat ? 0.92 : 0.38),
      );
      canvas.drawCircle(
        offset,
        socketRadius * 0.78,
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      canvas.drawCircle(
        offset,
        socketRadius,
        Paint()
          ..color = dark.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  void _drawHomeEntryArrows(Canvas canvas, BoardConfig board) {
    final g = geometry;
    // Turn cells on standard 4-player 15x15 board:
    // Red (0,7) -> right (0 rad)
    // Green (7,0) -> down (pi/2 rad)
    // Yellow (14,7) -> left (pi rad)
    // Blue (7,14) -> up (-pi/2 rad)
    const entries = [
      (0, 7, 0.0, 0),
      (7, 0, math.pi / 2, 1),
      (14, 7, math.pi, 2),
      (7, 14, -math.pi / 2, 3),
    ];

    for (final (col, row, angle, slotIdx) in entries) {
      if (slotIdx >= board.slots.length) continue;
      final rect = g.cellRect(col, row);
      final color = Color(board.slots[slotIdx].color.primaryHex);
      final r = rect.width * 0.28;

      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(angle);

      final arrowPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()
        ..moveTo(-r, 0)
        ..lineTo(r * 0.85, 0)
        ..moveTo(r * 0.2, -r * 0.65)
        ..lineTo(r * 0.9, 0)
        ..lineTo(r * 0.2, r * 0.65);

      canvas.drawPath(path, arrowPaint);
      canvas.restore();
    }
  }

  void _drawCenterHome(Canvas canvas, BoardConfig board) {
    final g = geometry;
    final rect = g.spanRect(6, 6, 3, 3);
    final cx = rect.center.dx;
    final cy = rect.center.dy;

    final triangles = [
      Path()
        ..moveTo(rect.left, rect.top)
        ..lineTo(cx, cy)
        ..lineTo(rect.left, rect.bottom)
        ..close(),
      Path()
        ..moveTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(cx, cy)
        ..close(),
      Path()
        ..moveTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(cx, cy)
        ..close(),
      Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(cx, cy)
        ..close(),
    ];

    for (var i = 0; i < triangles.length && i < board.slots.length; i++) {
      final color = Color(board.slots[i].color.primaryHex);
      canvas.drawPath(triangles[i], Paint()..color = color);
      canvas.drawPath(
        triangles[i],
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // Royal navy + gold center crown medallion.
    final medRadius = g.cellSize * 0.50;
    canvas.drawCircle(
      Offset(cx, cy),
      medRadius,
      Paint()..color = ArenaColors.navyDeep,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      medRadius,
      Paint()
        ..color = ArenaColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _drawStarPath(
      canvas,
      Offset(cx, cy),
      medRadius * 0.64,
      medRadius * 0.28,
      Paint()..color = ArenaColors.goldLight,
      null,
    );
  }

  void _drawLastMoveHighlight(Canvas canvas) {
    final g = geometry;
    final color = lastMoveColor ?? ArenaColors.gold;
    if (lastMoveFrom != null) {
      final center = g.centerOf(lastMoveFrom!);
      canvas.drawCircle(
        Offset(center.x, center.y),
        g.cellSize * 0.22,
        Paint()..color = color.withValues(alpha: 0.26),
      );
    }
    if (lastMoveTo != null) {
      final center = g.centerOf(lastMoveTo!);
      final rect = Rect.fromCenter(
        center: Offset(center.x, center.y),
        width: g.cellSize * 0.90,
        height: g.cellSize * 0.90,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = color.withValues(alpha: 0.16),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()
          ..color = ArenaColors.gold.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
  }

  void _drawPathPreview(Canvas canvas) {
    if (previewPathCoords.isEmpty) return;
    final g = geometry;
    final accent = previewColor ?? ArenaColors.gold;
    final pulse = 0.5 + 0.5 * math.sin(_pulseTime * 1.4);

    // Dotted trail on intermediate hop cells.
    for (var i = 0; i < previewPathCoords.length - 1; i++) {
      final c = g.centerOf(previewPathCoords[i]);
      final offset = Offset(c.x, c.y);
      final dotR = g.cellSize * (0.16 + 0.03 * math.sin(_pulseTime * 1.5 - i * 0.6));
      canvas.drawCircle(
        offset,
        dotR * 1.45,
        Paint()..color = accent.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        offset,
        dotR,
        Paint()..color = accent.withValues(alpha: 0.92),
      );
      canvas.drawCircle(
        offset,
        dotR * 0.45,
        Paint()..color = const Color(0xFFFFFFFF),
      );
    }

    // Pulsing destination cell beacon (red crosshair ring if capture!).
    final dest = g.centerOf(previewPathCoords.last);
    final destOffset = Offset(dest.x, dest.y);
    final targetColor = previewIsCapture ? ArenaColors.danger : accent;
    final ringR = g.cellSize * (0.36 + pulse * 0.10);

    canvas.drawCircle(
      destOffset,
      ringR,
      Paint()..color = targetColor.withValues(alpha: 0.22 + pulse * 0.16),
    );
    canvas.drawCircle(
      destOffset,
      ringR,
      Paint()
        ..color = targetColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawCircle(
      destOffset,
      g.cellSize * 0.14,
      Paint()..color = previewIsCapture ? ArenaColors.danger : ArenaColors.goldLight,
    );
  }

  void _drawStarCell(Canvas canvas, Rect rect) {
    canvas.drawRect(
      rect.deflate(1.0),
      Paint()..color = ArenaColors.gold.withValues(alpha: 0.18),
    );
    _drawStarPath(
      canvas,
      rect.center,
      rect.width * 0.36,
      rect.width * 0.16,
      _starFillPaint,
      _starStrokePaint,
    );
  }

  void _drawStarPath(
    Canvas canvas,
    Offset center,
    double outerRadius,
    double innerRadius,
    Paint fillPaint,
    Paint? strokePaint,
  ) {
    final path = Path();
    const points = 5;
    for (var i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (math.pi / points) * i - math.pi / 2;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, fillPaint);
    if (strokePaint != null) {
      canvas.drawPath(path, strokePaint);
    }
  }
}
