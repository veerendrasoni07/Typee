import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/engine/easing_functions.dart';
import 'package:typemotion/domain/models/motion_path.dart';

class MotionPathSample {
  final double x;
  final double y;
  final double angleRad;

  const MotionPathSample({
    required this.x,
    required this.y,
    required this.angleRad,
  });
}

class MotionPathEvaluator {
  MotionPathEvaluator._();

  /// Evaluates a cubic Bezier spline at [localTimeSec], returning normalized
  /// canvas coordinates (0..1) and tangent angle in radians.
  static MotionPathSample? evaluate(
    MotionPathConfig? config,
    double localTimeSec,
  ) {
    if (config == null || !config.enabled || config.points.length < 2) {
      return null;
    }

    final span = (config.endTimeSec - config.startTimeSec).clamp(0.05, 60.0);
    final rawT = ((localTimeSec - config.startTimeSec) / span).clamp(0.0, 1.0);
    final u = EasingFunctions.evaluate(config.easing, rawT).clamp(0.0, 1.0);

    final pts = config.points;
    final segCount = config.closed ? pts.length : pts.length - 1;
    if (segCount <= 0) return null;

    final scaled = u * segCount;
    final segIndex = scaled.floor().clamp(0, segCount - 1);
    final segT = (scaled - segIndex).clamp(0.0, 1.0);

    final p0 = pts[segIndex];
    final p1 = pts[(segIndex + 1) % pts.length];

    final c1x = p0.x + p0.handleOutDx;
    final c1y = p0.y + p0.handleOutDy;
    final c2x = p1.x + p1.handleInDx;
    final c2y = p1.y + p1.handleInDy;

    final pos = _cubicPoint(p0.x, p0.y, c1x, c1y, c2x, c2y, p1.x, p1.y, segT);
    final tan = _cubicTangent(p0.x, p0.y, c1x, c1y, c2x, c2y, p1.x, p1.y, segT);

    return MotionPathSample(
      x: pos.dx,
      y: pos.dy,
      angleRad: math.atan2(tan.dy, tan.dx),
    );
  }

  /// Builds a Flutter Path in pixel coordinates for overlay display & editing.
  static Path buildPixelPath(MotionPathConfig config, Size canvasSize) {
    final path = Path();
    final pts = config.points;
    if (pts.isEmpty) return path;

    path.moveTo(pts.first.x * canvasSize.width, pts.first.y * canvasSize.height);
    final segCount = config.closed ? pts.length : pts.length - 1;
    for (int i = 0; i < segCount; i++) {
      final p0 = pts[i];
      final p1 = pts[(i + 1) % pts.length];
      path.cubicTo(
        (p0.x + p0.handleOutDx) * canvasSize.width,
        (p0.y + p0.handleOutDy) * canvasSize.height,
        (p1.x + p1.handleInDx) * canvasSize.width,
        (p1.y + p1.handleInDy) * canvasSize.height,
        p1.x * canvasSize.width,
        p1.y * canvasSize.height,
      );
    }
    if (config.closed) path.close();
    return path;
  }

  static Offset _cubicPoint(
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    double t,
  ) {
    final inv = 1.0 - t;
    final b0 = inv * inv * inv;
    final b1 = 3.0 * inv * inv * t;
    final b2 = 3.0 * inv * t * t;
    final b3 = t * t * t;
    return Offset(
      b0 * x0 + b1 * x1 + b2 * x2 + b3 * x3,
      b0 * y0 + b1 * y1 + b2 * y2 + b3 * y3,
    );
  }

  static Offset _cubicTangent(
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    double t,
  ) {
    final inv = 1.0 - t;
    final dx = 3.0 * inv * inv * (x1 - x0) +
        6.0 * inv * t * (x2 - x1) +
        3.0 * t * t * (x3 - x2);
    final dy = 3.0 * inv * inv * (y1 - y0) +
        6.0 * inv * t * (y2 - y1) +
        3.0 * t * t * (y3 - y2);
    return Offset(dx, dy);
  }
}
