import 'package:material_ui/material_ui.dart';

import '../../services/settings_service.dart';
import '../../theme/arena_theme.dart';

/// Fast, sleek branded splash displaying `assets/logo.png` in deep navy & gold.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.settings,
    required this.onFinished,
  });

  final SettingsController settings;
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _scale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();

    Future<void>.delayed(const Duration(milliseconds: 1050), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings.strings;

    return Scaffold(
      backgroundColor: ArenaColors.navyBg,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 156,
                  height: 156,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: ArenaColors.gold.withValues(alpha: 0.25),
                        blurRadius: 34,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: Image.asset(
                      'assets/logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  s.appTitle,
                  style: const TextStyle(
                    color: ArenaColors.gold,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.tagline,
                  style: const TextStyle(
                    color: ArenaColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
