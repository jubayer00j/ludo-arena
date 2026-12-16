import 'dart:ui';

import 'package:flame/components.dart';

import '../../engine/engine.dart';

/// Maps logical `BoardConfig` grid coordinates onto pixel space inside Flame.
class BoardGeometry {
  BoardGeometry({
    required this.boardConfig,
    required this.boardOrigin,
    required this.boardSide,
  });

  final BoardConfig boardConfig;
  final Vector2 boardOrigin;
  final double boardSide;

  double get cellSize => boardSide / boardConfig.gridSize;

  /// Returns pixel center of a logical `GridCoord`.
  Vector2 centerOf(GridCoord coord) {
    return Vector2(
      boardOrigin.x + (coord.x + 0.5) * cellSize,
      boardOrigin.y + (coord.y + 0.5) * cellSize,
    );
  }

  /// Returns pixel `Rect` for an integer grid cell `(col, row)`.
  Rect cellRect(int col, int row) {
    return Rect.fromLTWH(
      boardOrigin.x + col * cellSize,
      boardOrigin.y + row * cellSize,
      cellSize,
      cellSize,
    );
  }

  /// Returns pixel `Rect` spanning multiple grid cells.
  Rect spanRect(double col, double row, double widthCells, double heightCells) {
    return Rect.fromLTWH(
      boardOrigin.x + col * cellSize,
      boardOrigin.y + row * cellSize,
      widthCells * cellSize,
      heightCells * cellSize,
    );
  }

  /// Computes a neat cluster offset when multiple tokens occupy the same cell.
  Vector2 stackOffset(int indexInStack, int stackCount) {
    if (stackCount <= 1) return Vector2.zero();
    final spread = cellSize * (stackCount == 2 ? 0.21 : 0.23);
    if (stackCount == 2) {
      return indexInStack == 0
          ? Vector2(-spread, -spread * 0.35)
          : Vector2(spread, spread * 0.35);
    }
    if (stackCount == 3) {
      const pts = [
        Offset(0, -1),
        Offset(-0.95, 0.7),
        Offset(0.95, 0.7),
      ];
      final p = pts[indexInStack % 3];
      return Vector2(p.dx * spread, p.dy * spread);
    }
    // 4 or more tokens arranged in a 2x2 cluster.
    const pts = [
      Offset(-0.9, -0.9),
      Offset(0.9, -0.9),
      Offset(-0.9, 0.9),
      Offset(0.9, 0.9),
    ];
    final p = pts[indexInStack % 4];
    return Vector2(p.dx * spread, p.dy * spread);
  }

  /// Scale factor applied to tokens sharing a cell so all remain readable.
  double stackScale(int stackCount) {
    if (stackCount <= 1) return 1.0;
    if (stackCount == 2) return 0.80;
    return 0.70;
  }
}
