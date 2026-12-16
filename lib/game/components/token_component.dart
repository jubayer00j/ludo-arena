import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';

/// Map-pin shaped token ("guti") with glossy colored head, white rim, pointed
/// tail, drop shadow, strong movable bounce + dual gold halo + scale-up,
/// dimming for non-movable tokens during selection, cell-by-cell hop arc, and
/// spinning capture return flight.
class TokenComponent extends PositionComponent {
  TokenComponent({
    required this.tokenId,
    required this.palette,
    required double cellSize,
  }) : _cellSize = cellSize {
    anchor = Anchor.center;
    size = Vector2.all(cellSize * 1.5);
  }

  final String tokenId;
  final PlayerColorPalette palette;

  double _cellSize;
  double targetScale = 1.0;
  bool isMovable = false;
  bool isDimmed = false;

  double _pulseTime = 0;
  double _jumpOffsetY = 0;
  double _hopScaleBoost = 1.0;
  double _spinAngle = 0;
  bool _isSpinningReturn = false;

  List<Vector2>? _waypoints;
  Vector2? _segmentStart;
  int _waypointIndex = 0;
  double _segmentElapsed = 0;
  double _segmentDuration = 0.12;
  double _jumpArcHeight = 14.0;
  VoidCallback? _onStepLanded;
  Completer<void>? _animCompleter;

  bool get isAnimating => _waypoints != null;

  void updateCellSize(double cellSize) {
    _cellSize = cellSize;
    size = Vector2.all(cellSize * 1.5);
  }

  /// Hops cell-by-cell across [waypoints] with a crisp parabolic arc and per-hop callback.
  Future<void> animateAlong(
    List<Vector2> waypoints, {
    double stepDuration = 0.12,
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
    _isSpinningReturn = false;
    _spinAngle = 0;
    priority = 40;
    return _animCompleter!.future;
  }

  /// Flies the captured token back to its yard with a dramatic spin & high arc.
  Future<void> animateCaptureReturn(
    Vector2 yardPos, {
    double duration = 0.48,
  }) {
    _animCompleter?.complete();
    _animCompleter = Completer<void>();
    _waypoints = [yardPos];
    _segmentStart = position.clone();
    _waypointIndex = 0;
    _segmentElapsed = 0;
    _segmentDuration = duration;
    _jumpArcHeight = _cellSize * 1.75;
    _onStepLanded = null;
    _isSpinningReturn = true;
    _spinAngle = 0;
    priority = 48;
    return _animCompleter!.future;
  }

  void snapTo(Vector2 pos, {double scale = 1.0}) {
    if (!isAnimating) {
      position.setFrom(pos);
      targetScale = scale;
      _jumpOffsetY = 0;
      _hopScaleBoost = 1.0;
      _spinAngle = 0;
      _isSpinningReturn = false;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt * 6.0;

    final waypoints = _waypoints;
    if (waypoints != null && _segmentStart != null) {
      _segmentElapsed += dt;
      final t = (_segmentElapsed / _segmentDuration).clamp(0.0, 1.0);
      final eased = _isSpinningReturn
          ? (1 - math.pow(1 - t, 2).toDouble())
          : (t < 0.5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2);
      final target = waypoints[_waypointIndex];
      position.setValues(
        _segmentStart!.x + (target.x - _segmentStart!.x) * eased,
        _segmentStart!.y + (target.y - _segmentStart!.y) * eased,
      );
      final arc = math.sin(t * math.pi);
      _jumpOffsetY = -arc * _jumpArcHeight;
      _hopScaleBoost = 1.0 + arc * (_isSpinningReturn ? 0.28 : 0.18);
      if (_isSpinningReturn) {
        _spinAngle = t * math.pi * 5.0;
      }

      if (t >= 1.0) {
        position.setFrom(target);
        _onStepLanded?.call();
        _waypointIndex++;
        if (_waypointIndex >= waypoints.length) {
          _waypoints = null;
          _segmentStart = null;
          _jumpOffsetY = 0;
          _hopScaleBoost = 1.0;
          _spinAngle = 0;
          _isSpinningReturn = false;
          priority = isMovable ? 30 : 10;
          final c = _animCompleter;
          _animCompleter = null;
          c?.complete();
        } else {
          _segmentStart = target.clone();
          _segmentElapsed = 0;
        }
      }
    } else if (isMovable) {
      priority = 30;
    } else {
      priority = 10;
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final movableActive = isMovable && !isAnimating;
    final pulse = 0.5 + 0.5 * math.sin(_pulseTime);

    // Slight scale-up (1.16x + gentle pulse) on movable tokens so they pop immediately!
    final movableScaleBoost = movableActive ? (1.16 + pulse * 0.06) : 1.0;
    final effectiveScale = targetScale * _hopScaleBoost * movableScaleBoost;
    final headR = _cellSize * 0.35 * effectiveScale;

    final dimAlpha = (isDimmed && !movableActive && !isAnimating) ? 0.44 : 1.0;
    final primary = Color(palette.primaryHex).withValues(alpha: dimAlpha);
    final light = Color(palette.lightHex).withValues(alpha: dimAlpha);
    final dark = Color(palette.darkHex).withValues(alpha: dimAlpha);

    final tipBase = Offset(center.dx, center.dy + _cellSize * 0.24 * targetScale);

    // Stronger, livelier rhythmic bounce for movable tokens!
    final bounceY = movableActive ? -(7.2 * math.sin(_pulseTime).abs() + 1.5) : 0.0;

    // 1) Stronger dual pulsing gold+white glow ring underneath movable tokens.
    if (movableActive) {
      final outerRx = headR * (1.42 + pulse * 0.44);
      final outerRy = headR * (0.82 + pulse * 0.24);
      canvas.drawOval(
        Rect.fromCenter(center: tipBase, width: outerRx * 2, height: outerRy * 2),
        Paint()
          ..color = ArenaColors.goldLight.withValues(alpha: 0.22 + (1 - pulse) * 0.32),
      );
      canvas.drawOval(
        Rect.fromCenter(center: tipBase, width: outerRx * 2, height: outerRy * 2),
        Paint()
          ..color = ArenaColors.goldLight.withValues(alpha: 0.72 + pulse * 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );

      final innerRx = headR * (1.05 + pulse * 0.16);
      final innerRy = headR * (0.60 + pulse * 0.10);
      canvas.drawOval(
        Rect.fromCenter(center: tipBase, width: innerRx * 2, height: innerRy * 2),
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 2) Soft elliptical drop shadow + colored anchor ring on the cell.
    final shadowScale = (1.0 - ((_jumpOffsetY.abs() + bounceY.abs()) / 56.0))
        .clamp(0.45, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(tipBase.dx, tipBase.dy + 1.5),
        width: headR * 1.65 * shadowScale,
        height: headR * 0.85 * shadowScale,
      ),
      Paint()..color = Color.fromRGBO(4, 10, 20, 0.34 * dimAlpha),
    );
    if (!isAnimating) {
      canvas.drawOval(
        Rect.fromCenter(
          center: tipBase,
          width: headR * 1.25,
          height: headR * 0.62,
        ),
        Paint()
          ..color = primary.withValues(alpha: 0.85 * dimAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 3) Draw the map-pin body.
    final pinTip = Offset(tipBase.dx, tipBase.dy + _jumpOffsetY + bounceY);
    final headCenter = Offset(pinTip.dx, pinTip.dy - headR * 1.58);

    canvas.save();
    if (_spinAngle != 0) {
      final pivot = Offset(pinTip.dx, pinTip.dy - headR * 0.95);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(_spinAngle);
      canvas.translate(-pivot.dx, -pivot.dy);
    }

    final pinPath = _buildPinPath(headCenter, pinTip, headR);
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: dimAlpha),
            const Color(0xFFE7ECF2).withValues(alpha: dimAlpha),
          ],
        ).createShader(
          Rect.fromCircle(center: headCenter, radius: headR * 1.6),
        ),
    );

    canvas.drawPath(
      pinPath,
      Paint()
        ..color = movableActive
            ? ArenaColors.gold
            : ArenaColors.navyDeep.withValues(alpha: dimAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = movableActive ? 2.2 : 1.35
        ..strokeJoin = StrokeJoin.round,
    );

    // Glossy colored jewel sphere inside the pin head.
    final jewelR = headR * 0.72;
    canvas.drawCircle(
      headCenter,
      jewelR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [light, primary, dark],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: headCenter, radius: jewelR)),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          headCenter.dx - jewelR * 0.30,
          headCenter.dy - jewelR * 0.30,
        ),
        width: jewelR * 0.46,
        height: jewelR * 0.28,
      ),
      Paint()..color = Color.fromRGBO(255, 255, 255, 0.80 * dimAlpha),
    );

    canvas.restore();
  }

  Path _buildPinPath(Offset headCenter, Offset tip, double r) {
    final path = Path();
    final rect = Rect.fromCircle(center: headCenter, radius: r);
    const startAngle = 0.58;
    const sweepAngle = -(math.pi + 2 * 0.58);
    path.arcTo(rect, startAngle, sweepAngle, true);

    path.quadraticBezierTo(
      headCenter.dx - r * 0.68,
      headCenter.dy + r * 1.02,
      tip.dx,
      tip.dy,
    );
    path.quadraticBezierTo(
      headCenter.dx + r * 0.68,
      headCenter.dy + r * 1.02,
      headCenter.dx + r * math.cos(startAngle),
      headCenter.dy + r * math.sin(startAngle),
    );
    path.close();
    return path;
  }
}
