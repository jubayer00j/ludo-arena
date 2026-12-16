import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_arena/engine/engine.dart';
import 'package:ludo_arena/game/components/board_geometry.dart';

void main() {
  group('BoardGeometry multi-token side-by-side stacking', () {
    final geometry = BoardGeometry(
      boardConfig: BoardConfig.standard4Player,
      boardOrigin: Vector2.zero(),
      boardSide: 375, // 25px per cell on 15x15 grid
    );

    test('single token sits centered at full scale', () {
      expect(geometry.stackOffset(0, 1), Vector2.zero());
      expect(geometry.stackScale(1), 1.0);
    });

    test('2, 3, and 4 stacked tokens shrink and have distinct non-overlapping offsets', () {
      for (final count in [2, 3, 4]) {
        expect(geometry.stackScale(count), lessThan(1.0));
        final offsets = List.generate(
          count,
          (i) => geometry.stackOffset(i, count),
        );
        for (var i = 0; i < count; i++) {
          for (var j = i + 1; j < count; j++) {
            expect(offsets[i].distanceTo(offsets[j]), greaterThan(5.0));
          }
        }
      }
    });
  });
}
