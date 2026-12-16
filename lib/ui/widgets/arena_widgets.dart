import 'package:material_ui/material_ui.dart';

import '../../theme/arena_theme.dart';

/// Glossy metallic gold primary CTA button with top highlight sheen and shadow.
class ArenaGlossButton extends StatefulWidget {
  const ArenaGlossButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;

  @override
  State<ArenaGlossButton> createState() => _ArenaGlossButtonState();
}

class _ArenaGlossButtonState extends State<ArenaGlossButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFBE6A4),
                ArenaColors.gold,
                Color(0xFFC09333),
              ],
              stops: [0.0, 0.52, 1.0],
            ),
            border: Border.all(
              color: const Color(0xFFFFF2C6),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: ArenaColors.gold.withValues(alpha: 0.34),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
              const BoxShadow(
                color: Color(0x88040A14),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Subtle top glossy highlight strip.
              Positioned(
                top: 2,
                left: 10,
                right: 10,
                height: widget.height * 0.34,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.36),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: ArenaColors.navyDeep, size: 24),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: ArenaColors.navyDeep,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
