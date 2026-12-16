import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';

/// Visual token pawn/gem rendered on the Flame board with smooth hop-by-hop
/// parabolic arc movement, capture return flight, and pulsing movable halo.
class TokenComponent extends PositionComponent {
  TokenComponent({
    required this.tokenId,
    required this.palette,
    required double radius,
  }) : _baseRadius = radius {
    anchor = Anchor.center;
    size = Vector2.all(radius * 2);
  }

  final String tokenId;
  final PlayerColorPalette palette;

  double _baseRadius;
  double targetScale = 1.0;
  bool isMovable = false;

  double _pulseTime = 0;
  double _jumpOffsetY = 0;
  double _hopScaleBoost = 1.0;

  // Step-by-step hop animation state.
  List<Vector2>? _waypoints;
  Vector2? _segmentStart;
  int _waypointIndex = 0;
  double _segmentElapsed = 0;
  double _segmentDuration = 0.115;
  double _jumpArcHeight = 14.0;
  VoidCallback? _onStepLanded;
  Completer<void>? _animCompleter;

  bool get isAnimating => _waypoints != null;

  double get baseRadius => _baseRadius;

  void updateRadius(double radius) {
    _baseRadius = radius;
    size = Vector2.all(radius * 2);
  }

  /// Animates the token smoothly across [waypoints] one hop at a time.
  Future<void> animateAlong(
    List<Vector2> waypoints, {
    double stepDuration = 0.115,
    double jumpHeight = 14.0,
    VoidCallback? onStepLanded,
  }) {
    if (waypoints.isEmpty) return Future<void>.value();
    _animCompleter?.complete();
    _animCompleter = Completer<void>();
    _waypoints = waypoints;
    _segmentStart = position.clone();
    _waypointIndex = 0;
    _segmentElapsed = 0;
    _segmentDuration = stepDuration;
    _jumpArcHeight = jumpHeight;
    _onStepLanded = onStepLanded;
    priority = 30;
    return _animCompleter!.future;
  }

  /// Snaps token to [pos] immediately (used on initial layout or resize).
  void snapTo(Vector2 pos, {double scale = 1.0}) {
    if (!isAnimating) {
      position.setFrom(pos);
      targetScale = scale;
      _jumpOffsetY = 0;
      _hopScaleBoost = 1.0;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt * 4.5;

    final waypoints = _waypoints;
    if (waypoints != null && _segmentStart != null) {
      _segmentElapsed += dt;
      final t = (_segmentElapsed / _segmentDuration).clamp(0.0, 1.0);
      // Ease-in-out cubic horizontal progress + parabolic hop height.
      final eased = t < 0.5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2;
      final target = waypoints[_waypointIndex];
      position.setValues(
        _segmentStart!.x + (target.x - _segmentStart!.x) * eased,
        _segmentStart!.y + (target.y - _segmentStart!.y) * eased,
      );
      final arc = math.sin(t * math.pi);
      _jumpOffsetY = -arc * _jumpArcHeight;
      _hopScaleBoost = 1.0 + arc * 0.20;

      if (t >= 1.0) {
        position.setFrom(target);
        _onStepLanded?.call();
        _waypointIndex++;
        if (_waypointIndex >= waypoints.length) {
          _waypoints = null;
          _segmentStart = null;
          _jumpOffsetY = 0;
          _hopScaleBoost = 1.0;
          priority = isMovable ? 20 : 10;
          final c = _animCompleter;
          _animCompleter = null;
          c?.complete();
        } else {
          _segmentStart = target.clone();
          _segmentElapsed = 0;
        }
      }
    } else if (isMovable) {
      priority = 20;
    } else {
      priority = 10;
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final effectiveScale = targetScale * _hopScaleBoost;
    final r = _baseRadius * effectiveScale;

    final bobY = (!isAnimating && isMovable)
        ? -2.5 * (0.5 + 0.5 * math.sin(_pulseTime))
        : 0.0;
    final tokenCenter = Offset(center.dx, center.dy + _jumpOffsetY + bobY);

    // 1) Pulsing golden halo for legal movable tokens.
    if (isMovable && !isAnimating) {
      final pulse = 0.5 + 0.5 * math.sin(_pulseTime);
      canvas.drawCircle(
        center,
        r * (1.28 + pulse * 0.24),
        Paint()
          ..color = ArenaColors.goldLight.withValues(alpha: 0.30 + pulse * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      canvas.drawCircle(
        center,
        r * 1.18,
        Paint()..color = ArenaColors.gold.withValues(alpha: 0.16),
      );
    }

    // 2) Ground contact shadow (shrinks slightly during hop).
    final shadowScale = (1.0 - (_jumpOffsetY.abs() / 48.0)).clamp(0.55, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + r * 0.42),
        width: r * 1.75 * shadowScale,
        height: r * 0.92 * shadowScale,
      ),
      Paint()..color = const Color(0x66040A14),
    );

    // 3) Outer brushed-gold rim matching logo gems.
    canvas.drawCircle(
      tokenCenter,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            ArenaColors.goldLight,
            ArenaColors.gold,
            ArenaColors.goldDark,
          ],
        ).createShader(Rect.fromCircle(center: tokenCenter, radius: r)),
    );

    // 4) Glossy jewel body in player's palette.
    final innerR = r * 0.80;
    canvas.drawCircle(
      tokenCenter,
      innerR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [
            Color(palette.lightHex),
            Color(palette.primaryHex),
            Color(palette.darkHex),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: tokenCenter, radius: innerR)),
    );

    // 5) Subtle inner jewel ring + crisp specular gleam.
    canvas.drawCircle(
      tokenCenter,
      innerR * 0.56,
      Paint()
        ..color = const Color(0x45FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          tokenCenter.dx - innerR * 0.30,
          tokenCenter.dy - innerR * 0.32,
        ),
        width: innerR * 0.46,
        height: innerR * 0.28,
      ),
      Paint()..color = const Color(0xAAFFFFFF),
    );
  }
}
