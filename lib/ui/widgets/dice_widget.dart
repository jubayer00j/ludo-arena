import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/arena_theme.dart';

/// Animated navy-and-gold die with crisp pips, roll tumble/bounce animation,
/// tap-to-roll aura, and consecutive-6 streak indicator.
class ArenaDiceWidget extends StatefulWidget {
  const ArenaDiceWidget({
    super.key,
    required this.value,
    required this.accentColor,
    required this.canRoll,
    required this.isRolling,
    required this.consecutiveSixes,
    required this.onRoll,
    this.rollLabel = 'ROLL',
  });

  final int value;
  final Color accentColor;
  final bool canRoll;
  final bool isRolling;
  final int consecutiveSixes;
  final VoidCallback onRoll;
  final String rollLabel;

  @override
  State<ArenaDiceWidget> createState() => _ArenaDiceWidgetState();
}

class _ArenaDiceWidgetState extends State<ArenaDiceWidget>
    with TickerProviderStateMixin {
  late final AnimationController _rollController;
  late final AnimationController _pulseController;
  int _displayFace = 1;
  final _visualRng = math.Random();

  @override
  void initState() {
    super.initState();
    _displayFace = widget.value.clamp(1, 6);
    _rollController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(() {
        if (widget.isRolling && _rollController.value < 0.85) {
          final next = _visualRng.nextInt(6) + 1;
          if (next != _displayFace) {
            setState(() => _displayFace = next);
          }
        }
      });

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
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

    return GestureDetector(
      onTap: widget.canRoll && !widget.isRolling ? widget.onRoll : null,
      child: AnimatedBuilder(
        animation: Listenable.merge([_rollController, _pulseController]),
        builder: (context, child) {
          final rollT = _rollController.value;
          final angle = widget.isRolling
              ? math.sin(rollT * math.pi * 4) * 0.34
              : 0.0;
          final bounceScale = widget.isRolling
              ? 1.0 + math.sin(rollT * math.pi) * 0.16
              : (widget.canRoll
                  ? 1.0 + _pulseController.value * 0.05
                  : 0.96);
          final glowAlpha = widget.canRoll
              ? 0.28 + _pulseController.value * 0.34
              : 0.10;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: bounceScale,
                child: Transform.rotate(
                  angle: angle,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          ArenaColors.ivory,
                          Color(0xFFE7DEC9),
                        ],
                      ),
                      border: Border.all(
                        color: widget.canRoll
                            ? ArenaColors.goldLight
                            : ArenaColors.goldDark,
                        width: widget.canRoll ? 2.8 : 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.accentColor.withValues(alpha: glowAlpha),
                          blurRadius: widget.canRoll ? 18 : 8,
                          spreadRadius: widget.canRoll ? 2 : 0,
                        ),
                        const BoxShadow(
                          color: Color(0x80040A14),
                          blurRadius: 10,
                          offset: Offset(0, 5),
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
              ),
              const SizedBox(height: 5),
              if (widget.consecutiveSixes > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final filled = i < widget.consecutiveSixes;
                    return Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? (widget.consecutiveSixes >= 2
                                ? ArenaColors.danger
                                : ArenaColors.gold)
                            : ArenaColors.navyElevated,
                        border: Border.all(
                          color: ArenaColors.gold.withValues(alpha: 0.5),
                          width: 0.8,
                        ),
                      ),
                    );
                  }),
                )
              else
                Text(
                  widget.canRoll ? widget.rollLabel : '',
                  style: TextStyle(
                    color: ArenaColors.goldLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
            ],
          );
        },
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
    final radius = size.width * 0.095;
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
