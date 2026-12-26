import 'dart:math' as math;
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/keyframe.dart';

class EasingFunctions {
  EasingFunctions._();

  static double evaluate(
    EasingType type,
    double t, {
    CubicBezierPoints? bezier,
  }) {
    final x = t.clamp(0.0, 1.0);
    switch (type) {
      case EasingType.linear:
        return x;
      case EasingType.easeInQuad:
        return x * x;
      case EasingType.easeOutQuad:
        final inv = 1.0 - x;
        return 1.0 - inv * inv;
      case EasingType.easeInOutQuad:
        return x < 0.5
            ? 2.0 * x * x
            : 1.0 - math.pow(-2.0 * x + 2.0, 2) / 2.0;
      case EasingType.easeIn:
        return x * x * x;
      case EasingType.easeOut:
        final inv = 1.0 - x;
        return 1.0 - inv * inv * inv;
      case EasingType.easeInOut:
        return x < 0.5
            ? 4.0 * x * x * x
            : 1.0 - math.pow(-2.0 * x + 2.0, 3) / 2.0;
      case EasingType.cubic:
        final inv = 1.0 - x;
        return 1.0 - inv * inv * inv * inv;
      case EasingType.back:
        return _backOut(x);
      case EasingType.bounce:
        return _bounceOut(x);
      case EasingType.elastic:
        return _elasticOut(x);
      case EasingType.customBezier:
        return (bezier ?? const CubicBezierPoints()).evaluate(x);
    }
  }

  /// Deterministic damped spring response from 0.0 -> 1.0 with natural overshoot.
  static double evaluateSpring(
    double t, {
    double stiffness = 180.0,
    double damping = 14.0,
  }) {
    final x = t.clamp(0.0, 1.0);
    if (x == 0.0) return 0.0;
    if (x == 1.0) return 1.0;

    final omega = math.sqrt(stiffness); // natural frequency (mass = 1)
    final zeta = damping / (2.0 * omega);
    // Evaluate over ~1.4s spring horizon scaled into t in [0, 1]
    final tau = x * 1.4;
    if (zeta < 1.0) {
      final omegaD = omega * math.sqrt(1.0 - zeta * zeta);
      final decay = math.exp(-zeta * omega * tau);
      final val = 1.0 -
          decay *
              (math.cos(omegaD * tau) +
                  (zeta * omega / omegaD) * math.sin(omegaD * tau));
      return val;
    } else {
      final decay = math.exp(-omega * tau);
      return 1.0 - decay * (1.0 + omega * tau);
    }
  }

  static double _backOut(double x) {
    const c1 = 1.70158;
    const c3 = c1 + 1.0;
    final xm1 = x - 1.0;
    return 1.0 + c3 * xm1 * xm1 * xm1 + c1 * xm1 * xm1;
  }

  static double _bounceOut(double x) {
    const n1 = 7.5625;
    const d1 = 2.75;
    if (x < 1 / d1) {
      return n1 * x * x;
    } else if (x < 2 / d1) {
      final t = x - 1.5 / d1;
      return n1 * t * t + 0.75;
    } else if (x < 2.5 / d1) {
      final t = x - 2.25 / d1;
      return n1 * t * t + 0.9375;
    } else {
      final t = x - 2.625 / d1;
      return n1 * t * t + 0.984375;
    }
  }

  static double _elasticOut(double x) {
    if (x == 0.0 || x == 1.0) return x;
    const c4 = (2.0 * math.pi) / 3.0;
    return math.pow(2.0, -10.0 * x) * math.sin((x * 10.0 - 0.75) * c4) + 1.0;
  }
}
