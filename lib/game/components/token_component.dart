import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../engine/engine.dart';
import '../../theme/arena_theme.dart';

/// Map-pin shaped Ludo token ("guti") with glossy colored head, crisp white
/// border, pointed bottom tail, soft drop shadow, pulsing bounce when movable,
/// cell-by-cell hop animation, and spinning capture return flight.
class TokenComponent extends PositionComponent {
  TokenComponent({
    required this.tokenId,
    required this.palette,
    required double cellSize,
  }) : _cellSize = cellSize {
    anchor = Anchor.center;
    size = Vector2.all(cellSize * 1.4);
  }

  final String tokenId;
  final PlayerColorPalette palette;

  double _cellSize;
  double targetScale = 1.0;
  bool isMovable = false;
  bool isSelected = false;

  double _pulseTime = 0;
  double _jumpOffsetY = 0;
  double _hopScaleBoost = 1.0;
  double _spinAngle = 0;
  bool _isSpinningReturn = false;

  // Step-by-step hop animation state.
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
    size = Vector2.all(cellSize * 1.4);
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
    priority = 35;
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
    priority = 45;
    return _animCompleter!.future;
  }

  /// Snaps token to [pos] immediately (used on initial layout or resize).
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
    _pulseTime += dt * 5.2;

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
        // 2.5 full spins while flying back to yard.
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
          priority = isSelected ? 28 : (isMovable ? 22 : 10);
          final c = _animCompleter;
          _animCompleter = null;
          c?.complete();
        } else {
          _segmentStart = target.clone();
          _segmentElapsed = 0;
        }
      }
    } else if (isSelected) {
      priority = 28;
    } else if (isMovable) {
      priority = 22;
    } else {
      priority = 10;
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final effectiveScale = targetScale * _hopScaleBoost;
    final headR = _cellSize * 0.35 * effectiveScale;
    final primary = Color(palette.primaryHex);
    final light = Color(palette.lightHex);
    final dark = Color(palette.darkHex);

    // Pin tip rests slightly below cell center so the pin stands upright over the cell.
    final tipBase = Offset(center.dx, center.dy + _cellSize * 0.24 * targetScale);

    // Gentle rhythmic bounce when movable (lifted extra when selected).
    final bounceY = (!isAnimating && isMovable)
        ? -(isSelected ? 4.5 : 3.2) * (0.5 + 0.5 * math.sin(_pulseTime)) -
            (isSelected ? 2.5 : 0.0)
        : 0.0;

    // 1) Pulsing golden glow ring underneath movable/selected tokens.
    if (isMovable && !isAnimating) {
      final pulse = 0.5 + 0.5 * math.sin(_pulseTime);
      final ringRx = headR * (1.28 + pulse * 0.32);
      final ringRy = headR * (0.72 + pulse * 0.18);
      canvas.drawOval(
        Rect.fromCenter(center: tipBase, width: ringRx * 2, height: ringRy * 2),
        Paint()
          ..color = (isSelected ? ArenaColors.goldLight : ArenaColors.gold)
              .withValues(alpha: 0.26 + pulse * 0.34),
      );
      canvas.drawOval(
        Rect.fromCenter(center: tipBase, width: ringRx * 2, height: ringRy * 2),
        Paint()
          ..color = ArenaColors.goldLight.withValues(alpha: 0.55 + pulse * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.4 : 1.8,
      );
    }

    // 2) Soft elliptical drop shadow + colored anchor ring on the board cell.
    final shadowScale = (1.0 - (_jumpOffsetY.abs() / 56.0)).clamp(0.45, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(tipBase.dx, tipBase.dy + 1.5),
        width: headR * 1.65 * shadowScale,
        height: headR * 0.85 * shadowScale,
      ),
      Paint()..color = const Color(0x55040A14),
    );
    if (!isAnimating) {
      canvas.drawOval(
        Rect.fromCenter(
          center: tipBase,
          width: headR * 1.25,
          height: headR * 0.62,
        ),
        Paint()
          ..color = primary.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 3) Draw the map-pin body (with optional spin during capture return).
    final pinTip = Offset(tipBase.dx, tipBase.dy + _jumpOffsetY + bounceY);
    final headCenter = Offset(pinTip.dx, pinTip.dy - headR * 1.58);

    canvas.save();
    if (_spinAngle != 0) {
      final pivot = Offset(pinTip.dx, pinTip.dy - headR * 0.95);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(_spinAngle);
      canvas.translate(-pivot.dx, -pivot.dy);
    }

    // Outer white teardrop map-pin shell with pointed tail.
    final pinPath = _buildPinPath(headCenter, pinTip, headR);
    canvas.drawPath(
      pinPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFE7ECF2)],
        ).createShader(
          Rect.fromCircle(center: headCenter, radius: headR * 1.6),
        ),
    );

    // Crisp outer rim stroke (gold when selected, dark navy normally for high contrast).
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = isSelected ? ArenaColors.gold : ArenaColors.navyDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.0 : 1.35
        ..strokeJoin = StrokeJoin.round,
    );

    // Glossy round colored head inside the white map-pin shell.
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

    // Specular glossy highlight dot on upper-left of pin head.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          headCenter.dx - jewelR * 0.30,
          headCenter.dy - jewelR * 0.30,
        ),
        width: jewelR * 0.46,
        height: jewelR * 0.28,
      ),
      Paint()..color = const Color(0xCCFFFFFF),
    );

    canvas.restore();
  }

  /// Constructs a clean teardrop/map-pin silhouette: circular top head tapering
  /// smoothly to a crisp pointed bottom tail at [tip].
  Path _buildPinPath(Offset headCenter, Offset tip, double r) {
    final path = Path();
    // Upper arc of the circular head from ~35 deg to ~145 deg going around the top.
    final rect = Rect.fromCircle(center: headCenter, radius: r);
    const startAngle = 0.58; // ~33 deg below right horizontal
    const sweepAngle = -(math.pi + 2 * 0.58); // around the top to left side
    path.arcTo(rect, startAngle, sweepAngle, true);

    // Smooth curved left taper down to pointed tip.
    path.quadraticBezierTo(
      headCenter.dx - r * 0.68,
      headCenter.dy + r * 1.02,
      tip.dx,
      tip.dy,
    );

    // Smooth curved right taper back up to right shoulder of head.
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
