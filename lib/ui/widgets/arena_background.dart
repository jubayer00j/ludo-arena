import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/arena_theme.dart';

/// Premium navy-and-gold patterned backdrop with optional lightweight drifting
/// golden stardust and breathing royal halo (used on HomeScreen).
class ArenaBackground extends StatefulWidget {
  const ArenaBackground({
    super.key,
    required this.child,
    this.animated = false,
  });

  final Widget child;
  final bool animated;

  @override
  State<ArenaBackground> createState() => _ArenaBackgroundState();
}

class _ArenaBackgroundState extends State<ArenaBackground>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animated) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 12),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.22),
              radius: 1.15,
              colors: [
                Color(0xFF1A3E6D),
                ArenaColors.navyBg,
                ArenaColors.navyDeep,
              ],
            ),
          ),
        ),
        if (_controller != null)
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller!,
              builder: (context, _) => CustomPaint(
                painter: _ArenaTilePatternPainter(phase: _controller!.value),
              ),
            ),
          )
        else
          const RepaintBoundary(
            child: CustomPaint(
              painter: _ArenaTilePatternPainter(phase: 0.0),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class _ArenaTilePatternPainter extends CustomPainter {
  const _ArenaTilePatternPainter({required this.phase});

  final double phase;

  static const _motes = [
    (0.14, 0.18, 2.2, 1.0),
    (0.84, 0.14, 1.8, 1.4),
    (0.28, 0.36, 2.5, 0.8),
    (0.76, 0.34, 2.0, 1.2),
    (0.12, 0.62, 1.9, 1.5),
    (0.88, 0.58, 2.4, 0.9),
    (0.35, 0.78, 1.8, 1.3),
    (0.66, 0.82, 2.2, 1.1),
    (0.50, 0.10, 2.6, 0.7),
    (0.22, 0.88, 1.7, 1.6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const tile = 58.0;
    final diamondFill = Paint()
      ..color = const Color(0xFF1F477A).withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = ArenaColors.gold.withValues(alpha: 0.065)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final dotPaint = Paint()
      ..color = ArenaColors.gold.withValues(alpha: 0.085)
      ..style = PaintingStyle.fill;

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

        if ((r + c) % 3 == 0) {
          canvas.drawCircle(Offset(cx, cy), 2.1, dotPaint);
        } else if ((r + c) % 3 == 1) {
          canvas.drawCircle(Offset(cx - 4.5, cy - 4.5), 1.6, dotPaint);
          canvas.drawCircle(Offset(cx + 4.5, cy + 4.5), 1.6, dotPaint);
        }
      }
    }

    // Subtle breathing gold halo + drifting motes on animated screens (Home).
    if (phase > 0) {
      final breath = 0.5 + 0.5 * math.sin(phase * math.pi * 2);
      final auraRect = Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.23),
        width: size.width * 0.9,
        height: size.width * 0.9,
      );
      canvas.drawOval(
        auraRect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              ArenaColors.gold.withValues(alpha: 0.09 + breath * 0.06),
              Colors.transparent,
            ],
          ).createShader(auraRect),
      );

      for (var i = 0; i < _motes.length; i++) {
        final (fx, fy, r, speed) = _motes[i];
        final yShift = ((fy - phase * 0.18 * speed) % 1.0 + 1.0) % 1.0;
        final xShift = fx + math.sin((phase * 2 + i * 0.4) * math.pi) * 0.025;
        final twinkle = 0.35 + 0.65 * math.sin((phase * 4 + i) * math.pi).abs();
        canvas.drawCircle(
          Offset(xShift * size.width, yShift * size.height),
          r,
          Paint()..color = ArenaColors.goldLight.withValues(alpha: 0.42 * twinkle),
        );
      }
    }

    // Soft radial vignette so center content & board stand out crisply.
    final vignette = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [
          Colors.transparent,
          ArenaColors.navyDeep.withValues(alpha: 0.44),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant _ArenaTilePatternPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
