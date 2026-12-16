import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';
import 'board_geometry.dart';

/// Procedural 15x15 Ludo board component rendered with deep navy + gold craft.
///
/// Reuses pre-allocated `Paint` objects for smooth 60fps performance on low-end
/// 2GB RAM Android devices with minimal GC overhead.
class BoardComponent extends Component {
  BoardComponent({required this.geometry});

  BoardGeometry geometry;
  int activeSlotIndex = 0;
  Set<int> activeSlotIndices = const {0, 1, 2, 3};
  double _pulseTime = 0;

  final Paint _frameFillPaint = Paint()..color = ArenaColors.navyDeep;
  final Paint _goldBorderPaint = Paint()
    ..color = ArenaColors.gold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final Paint _innerGoldBorderPaint = Paint()
    ..color = ArenaColors.gold.withValues(alpha: 0.45)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  final Paint _cellFillPaint = Paint()..color = ArenaColors.boardTrackCell;
  final Paint _cellStrokePaint = Paint()
    ..color = const Color(0xFFB4C0D0)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.85;
  final Paint _starGoldPaint = Paint()
    ..color = ArenaColors.goldDark
    ..style = PaintingStyle.fill;
  final Paint _starStrokePaint = Paint()
    ..color = ArenaColors.gold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt * 3.2;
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

    // Outer luxury navy + gold bezel.
    const bezelPad = 6.0;
    final outerRRect = RRect.fromRectAndRadius(
      boardRect.inflate(bezelPad),
      const Radius.circular(14),
    );
    canvas.drawRRect(outerRRect, _frameFillPaint);
    canvas.drawRRect(outerRRect, _goldBorderPaint);

    // Clip inner board square cleanly.
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(8)),
    );

    // Fill board base.
    canvas.drawRect(boardRect, _cellFillPaint);

    // 1) Render 52 main track cells.
    final startTrackToColor = <int, Color>{};
    for (final slot in board.slots) {
      startTrackToColor[slot.startTrackIndex] = Color(slot.color.primaryHex);
    }

    for (var i = 0; i < board.mainTrackCoords.length; i++) {
      final coord = board.mainTrackCoords[i];
      final rect = g.cellRect(coord.x.round(), coord.y.round());
      final startColor = startTrackToColor[i];

      if (startColor != null) {
        canvas.drawRect(rect, Paint()..color = startColor);
        canvas.drawRect(rect, _cellStrokePaint);
        _drawStartArrow(canvas, rect, i);
      } else {
        canvas.drawRect(rect, _cellFillPaint);
        canvas.drawRect(rect, _cellStrokePaint);
        if (board.isSafeTrackIndex(i)) {
          _drawStarCell(canvas, rect);
        }
      }
    }

    // 2) Render each slot's home column and corner yard.
    for (final slot in board.slots) {
      final primary = Color(slot.color.primaryHex);
      final isOccupiedSeat = activeSlotIndices.contains(slot.slotIndex);
      final isCurrentTurn = slot.slotIndex == activeSlotIndex;

      // Home column cells.
      for (final hc in slot.homeColumnCoords) {
        final rect = g.cellRect(hc.x.round(), hc.y.round());
        canvas.drawRect(
          rect,
          Paint()..color = primary.withValues(alpha: isOccupiedSeat ? 0.90 : 0.35),
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = ArenaColors.gold.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
      }

      // Corner yard (6x6).
      if (slot.yardOrigin != null) {
        _drawCornerYard(
          canvas,
          slot: slot,
          primary: primary,
          dark: Color(slot.color.darkHex),
          isOccupiedSeat: isOccupiedSeat,
          isCurrentTurn: isCurrentTurn,
        );
      }
    }

    // 3) Render center 3x3 home finish sanctuary.
    _drawCenterHome(canvas, board);

    canvas.restore();

    // Inner hairline gold frame around grid.
    canvas.drawRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(8)),
      _innerGoldBorderPaint,
    );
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

    // Rich colored outer border of yard.
    final yardPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary.withValues(alpha: isOccupiedSeat ? 1.0 : 0.38),
          dark.withValues(alpha: isOccupiedSeat ? 1.0 : 0.38),
        ],
      ).createShader(yardRect);
    canvas.drawRect(yardRect, yardPaint);

    // Recessed deep navy inner sanctuary box.
    final inset = g.cellSize * 0.78;
    final innerRect = yardRect.deflate(inset);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(g.cellSize * 0.42),
    );
    canvas.drawRRect(
      innerRRect,
      Paint()..color = ArenaColors.navyBg,
    );
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..color = isCurrentTurn
            ? ArenaColors.goldLight
            : ArenaColors.gold.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isCurrentTurn ? 2.4 : 1.2,
    );

    // Subtle pulsing turn aura around active player's yard.
    if (isCurrentTurn) {
      final pulse = 0.5 + 0.5 * math.sin(_pulseTime);
      canvas.drawRect(
        yardRect.deflate(2.0),
        Paint()
          ..color = ArenaColors.goldLight.withValues(alpha: 0.35 + pulse * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8 + pulse * 1.4,
      );
    }

    // 4 recessed token pedestals matching exact `yardSlotCoords`.
    final socketRadius = g.cellSize * 0.46;
    final socketFill = Paint()..color = ArenaColors.navySurface;
    final socketRing = Paint()
      ..color = primary.withValues(alpha: isOccupiedSeat ? 0.85 : 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (final coord in slot.yardSlotCoords) {
      final center = g.centerOf(coord);
      final offset = Offset(center.x, center.y);
      canvas.drawCircle(offset, socketRadius, socketFill);
      canvas.drawCircle(offset, socketRadius, socketRing);
    }
  }

  void _drawCenterHome(Canvas canvas, BoardConfig board) {
    final g = geometry;
    final rect = g.spanRect(6, 6, 3, 3);
    final cx = rect.center.dx;
    final cy = rect.center.dy;

    // 4 triangles matching slot order: 0=Left(Red), 1=Top(Green), 2=Right(Yellow), 3=Bottom(Blue).
    final triangles = [
      // Left (Red)
      Path()
        ..moveTo(rect.left, rect.top)
        ..lineTo(cx, cy)
        ..lineTo(rect.left, rect.bottom)
        ..close(),
      // Top (Green)
      Path()
        ..moveTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(cx, cy)
        ..close(),
      // Right (Yellow)
      Path()
        ..moveTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(cx, cy)
        ..close(),
      // Bottom (Blue)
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
          ..color = ArenaColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // Center navy + gold emblem medallion.
    final medRadius = g.cellSize * 0.56;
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
      medRadius * 0.62,
      medRadius * 0.28,
      Paint()..color = ArenaColors.gold,
      null,
    );
  }

  void _drawStarCell(Canvas canvas, Rect rect) {
    // Soft warm gold tint on star safe square.
    canvas.drawRect(
      rect.deflate(1.2),
      Paint()..color = ArenaColors.gold.withValues(alpha: 0.22),
    );
    _drawStarPath(
      canvas,
      rect.center,
      rect.width * 0.34,
      rect.width * 0.15,
      _starGoldPaint,
      _starStrokePaint,
    );
  }

  void _drawStartArrow(Canvas canvas, Rect rect, int trackIndex) {
    // Crisp white star emblem on each colored start safe square.
    _drawStarPath(
      canvas,
      rect.center,
      rect.width * 0.31,
      rect.width * 0.14,
      Paint()..color = const Color(0xFFFDFBF5).withValues(alpha: 0.90),
      null,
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
