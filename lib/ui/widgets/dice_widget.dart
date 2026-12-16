import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/arena_theme.dart';

/// Per-player animated die rendered inside each player's corner dock.
///
/// Only the active player's die glows, pulses, and accepts taps; inactive
/// players' dice sit calmly dimmed showing their last roll.
class ArenaDiceWidget extends StatefulWidget {
  const ArenaDiceWidget({
    super.key,
    required this.value,
    required this.accentColor,
    required this.isActiveTurn,
    required this.canRoll,
    required this.isRolling,
    required this.onRoll,
    this.size = 46.0,
  });

  final int value;
  final Color accentColor;
  final bool isActiveTurn;
  final bool canRoll;
  final bool isRolling;
  final VoidCallback onRoll;
  final double size;

  @override
  State<ArenaDiceWidget> createState() => _ArenaDiceWidgetState();
}

class _ArenaDiceWidgetState extends State<ArenaDiceWidget>
    with TickerProviderStateMixin {
  late final AnimationController _rollController;
  late final AnimationController _pulseController;
  int _displayFace = 6;
  final _visualRng = math.Random();

  @override
  void initState() {
    super.initState();
    _displayFace = widget.value.clamp(1, 6);
    _rollController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 390),
    )..addListener(() {
        if (widget.isRolling && _rollController.value < 0.86) {
          final next = _visualRng.nextInt(6) + 1;
          if (next != _displayFace) {
            setState(() => _displayFace = next);
          }
        }
      });

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant ArenaDiceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _rollController.forward(from: 0);
    } else if (!widget.isRolling) {
      _displayFace = widget.value.clamp(1, 6);
    }
  }

  @override
  void dispose() {
    _rollController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = widget.isRolling ? _displayFace : widget.value.clamp(1, 6);
    final tappable = widget.isActiveTurn && widget.canRoll && !widget.isRolling;

    return GestureDetector(
      onTap: tappable ? widget.onRoll : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: widget.isActiveTurn ? 1.0 : 0.42,
        child: AnimatedBuilder(
          animation: Listenable.merge([_rollController, _pulseController]),
          builder: (context, _) {
            final rollT = _rollController.value;
            final angle = widget.isRolling
                ? math.sin(rollT * math.pi * 5) * 0.42
                : 0.0;
            final scale = widget.isRolling
                ? 1.0 + math.sin(rollT * math.pi) * 0.22
                : (tappable
                    ? 1.0 + _pulseController.value * 0.08
                    : 0.96);
            final glow = tappable
                ? 0.38 + _pulseController.value * 0.45
                : (widget.isActiveTurn ? 0.22 : 0.0);

            return Transform.scale(
              scale: scale,
              child: Transform.rotate(
                angle: angle,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.size * 0.24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFEBE4D4),
                      ],
                    ),
                    border: Border.all(
                      color: tappable
                          ? ArenaColors.goldLight
                          : (widget.isActiveTurn
                              ? ArenaColors.gold
                              : ArenaColors.goldDark),
                      width: tappable ? 2.4 : 1.6,
                    ),
                    boxShadow: [
                      if (glow > 0)
                        BoxShadow(
                          color: ArenaColors.gold.withValues(alpha: glow),
                          blurRadius: tappable ? 16 : 8,
                          spreadRadius: tappable ? 2 : 0,
                        ),
                      const BoxShadow(
                        color: Color(0x88040A14),
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _DiceFacePainter(
                      value: face,
                      pipColor: face == 6
                          ? ArenaColors.red
                          : ArenaColors.navyDeep,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DiceFacePainter extends CustomPainter {
  _DiceFacePainter({required this.value, required this.pipColor});

  final int value;
  final Color pipColor;

  static const Map<int, List<Offset>> _pips = {
    1: [Offset(0.5, 0.5)],
    2: [Offset(0.26, 0.26), Offset(0.74, 0.74)],
    3: [Offset(0.26, 0.26), Offset(0.5, 0.5), Offset(0.74, 0.74)],
    4: [
      Offset(0.26, 0.26),
      Offset(0.74, 0.26),
      Offset(0.26, 0.74),
      Offset(0.74, 0.74),
    ],
    5: [
      Offset(0.26, 0.26),
      Offset(0.74, 0.26),
      Offset(0.5, 0.5),
      Offset(0.26, 0.74),
      Offset(0.74, 0.74),
    ],
    6: [
      Offset(0.26, 0.22),
      Offset(0.74, 0.22),
      Offset(0.26, 0.50),
      Offset(0.74, 0.50),
      Offset(0.26, 0.78),
      Offset(0.74, 0.78),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = pipColor;
    final radius = size.width * 0.105;
    final points = _pips[value] ?? _pips[1]!;

    for (final pt in points) {
      canvas.drawCircle(
        Offset(size.width * pt.dx, size.height * pt.dy),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DiceFacePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.pipColor != pipColor;
}
