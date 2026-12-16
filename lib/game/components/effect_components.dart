import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../theme/arena_theme.dart';

class _Spark {
  _Spark({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
  });

  final double angle;
  final double speed;
  final double size;
  final Color color;
}

/// Radial shockwave and spark burst rendered on token capture or home finish.
class BurstEffectComponent extends PositionComponent {
  BurstEffectComponent({
    required Vector2 origin,
    required Color accentColor,
    int sparkCount = 16,
    this.duration = 0.55,
    this.maxRadius = 46.0,
  }) : _accentColor = accentColor {
    position = origin.clone();
    priority = 40;
    final rng = math.Random();
    _sparks = List<_Spark>.generate(sparkCount, (i) {
      final baseAngle = (2 * math.pi * i / sparkCount) + (rng.nextDouble() - 0.5) * 0.3;
      return _Spark(
        angle: baseAngle,
        speed: maxRadius * (0.7 + rng.nextDouble() * 0.9),
        size: 2.4 + rng.nextDouble() * 2.8,
        color: i.isEven ? ArenaColors.goldLight : accentColor,
      );
    });
  }

  final Color _accentColor;
  final double duration;
  final double maxRadius;
  late final List<_Spark> _sparks;
  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    final easeOut = 1 - math.pow(1 - t, 3).toDouble();
    final alpha = (1.0 - t).clamp(0.0, 1.0);

    // Expanding shockwave ring.
    canvas.drawCircle(
      Offset.zero,
      maxRadius * easeOut,
      Paint()
        ..color = _accentColor.withValues(alpha: alpha * 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * (1 - t * 0.7),
    );

    // Sparks flying outward.
    for (final spark in _sparks) {
      final dist = spark.speed * easeOut;
      final dx = math.cos(spark.angle) * dist;
      final dy = math.sin(spark.angle) * dist;
      canvas.drawCircle(
        Offset(dx, dy),
        spark.size * (1 - t * 0.5),
        Paint()..color = spark.color.withValues(alpha: alpha),
      );
    }
  }
}

class _ConfettiPiece {
  _ConfettiPiece({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.spin,
    required this.width,
    required this.height,
    required this.color,
  });

  double x;
  double y;
  final double vx;
  final double vy;
  double rotation;
  final double spin;
  final double width;
  final double height;
  final Color color;
}

/// Lightweight victory confetti shower across the board (zero sprite overhead).
class WinConfettiComponent extends Component {
  WinConfettiComponent({
    required this.areaSize,
    this.duration = 4.0,
    int count = 56,
  }) {
    priority = 50;
    final rng = math.Random();
    const palette = [
      ArenaColors.gold,
      ArenaColors.goldLight,
      ArenaColors.red,
      ArenaColors.green,
      ArenaColors.yellow,
      ArenaColors.blue,
    ];
    _pieces = List<_ConfettiPiece>.generate(count, (_) {
      return _ConfettiPiece(
        x: rng.nextDouble() * areaSize.x,
        y: -rng.nextDouble() * areaSize.y * 0.45,
        vx: (rng.nextDouble() - 0.5) * 70,
        vy: 85 + rng.nextDouble() * 145,
        rotation: rng.nextDouble() * math.pi * 2,
        spin: (rng.nextDouble() - 0.5) * 7,
        width: 5 + rng.nextDouble() * 5,
        height: 8 + rng.nextDouble() * 7,
        color: palette[rng.nextInt(palette.length)],
      );
    });
  }

  final Vector2 areaSize;
  final double duration;
  late final List<_ConfettiPiece> _pieces;
  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    for (final p in _pieces) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rotation += p.spin * dt;
    }
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final fade = _elapsed > duration - 0.8
        ? ((duration - _elapsed) / 0.8).clamp(0.0, 1.0)
        : 1.0;
    for (final p in _pieces) {
      if (p.y < -20 || p.y > areaSize.y + 20) continue;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.width, height: p.height),
          const Radius.circular(1.5),
        ),
        Paint()..color = p.color.withValues(alpha: fade * 0.92),
      );
      canvas.restore();
    }
  }
}
