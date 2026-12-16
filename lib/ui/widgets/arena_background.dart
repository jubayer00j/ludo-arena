import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/arena_theme.dart';

/// Lightweight vector geometric navy-and-gold arena backdrop inspired by classic
/// board-game tile patterns — zero bitmap textures, smooth on 2GB RAM phones.
class ArenaBackground extends StatelessWidget {
  const ArenaBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.15),
              radius: 1.15,
              colors: [
                Color(0xFF15345C),
                ArenaColors.navyBg,
                ArenaColors.navyDeep,
              ],
            ),
          ),
        ),
        const RepaintBoundary(
          child: CustomPaint(
            painter: _ArenaTilePatternPainter(),
          ),
        ),
        child,
      ],
    );
  }
}

class _ArenaTilePatternPainter extends CustomPainter {
  const _ArenaTilePatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const tile = 58.0;
    final diamondFill = Paint()
      ..color = const Color(0xFF1D4373).withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = ArenaColors.gold.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final dotPaint = Paint()
      ..color = ArenaColors.gold.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    canvas.save();
    // Subtle angled diamond tiles & royal pips across the canvas.
    final cols = (size.width / tile).ceil() + 2;
    final rows = (size.height / tile).ceil() + 2;

    for (var r = -1; r < rows; r++) {
      for (var c = -1; c < cols; c++) {
        final cx = c * tile + (r.isOdd ? tile * 0.5 : 0.0);
        final cy = r * tile * 0.85;
        final half = tile * 0.34;

        final diamond = Path()
          ..moveTo(cx, cy - half)
          ..lineTo(cx + half, cy)
          ..lineTo(cx, cy + half)
          ..lineTo(cx - half, cy)
          ..close();

        if ((r + c).isEven) {
          canvas.drawPath(diamond, diamondFill);
        }
        canvas.drawPath(diamond, linePaint);

        // Tiny subtle dice-pip motif at alternating diamond centers.
        if ((r + c) % 3 == 0) {
          canvas.drawCircle(Offset(cx, cy), 2.1, dotPaint);
        } else if ((r + c) % 3 == 1) {
          canvas.drawCircle(Offset(cx - 4.5, cy - 4.5), 1.6, dotPaint);
          canvas.drawCircle(Offset(cx + 4.5, cy + 4.5), 1.6, dotPaint);
        }
      }
    }

    // Subtle radial corner vignette so the central board pops brightly.
    final vignette = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [
          Colors.transparent,
          ArenaColors.navyDeep.withValues(alpha: 0.42),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, vignette);

    // Prevent unused math warning if needed later.
    if (math.pi < 0) {}
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArenaTilePatternPainter oldDelegate) => false;
}
