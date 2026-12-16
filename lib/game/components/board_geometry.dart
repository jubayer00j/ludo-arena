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

  /// Arranges multiple tokens sharing a cell cleanly side-by-side so none overlap invisibly.
  Vector2 stackOffset(int indexInStack, int stackCount) {
    if (stackCount <= 1) return Vector2.zero();
    if (stackCount == 2) {
      final dx = cellSize * 0.23;
      return indexInStack == 0 ? Vector2(-dx, 0) : Vector2(dx, 0);
    }
    if (stackCount == 3) {
      final dx = cellSize * 0.28;
      final dy = cellSize * 0.14;
      return switch (indexInStack % 3) {
        0 => Vector2(-dx, dy * 0.5),
        1 => Vector2(0, -dy),
        _ => Vector2(dx, dy * 0.5),
      };
    }
    // 4+ tokens arranged in a crisp 2x2 side-by-side grid inside the cell.
    final dx = cellSize * 0.23;
    final dy = cellSize * 0.20;
    return switch (indexInStack % 4) {
      0 => Vector2(-dx, -dy),
      1 => Vector2(dx, -dy),
      2 => Vector2(-dx, dy),
      _ => Vector2(dx, dy),
    };
  }

  /// Scale factor applied to tokens sharing a cell so all pin heads stay clearly visible.
  double stackScale(int stackCount) {
    if (stackCount <= 1) return 1.0;
    if (stackCount == 2) return 0.74;
    if (stackCount == 3) return 0.64;
    return 0.58;
  }
}
