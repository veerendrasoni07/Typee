import 'dart:math' as math;
import 'package:typemotion/domain/models/animation_preset.dart';

class EasingFunctions {
  EasingFunctions._();

  static double evaluate(EasingType type, double t) {
    final x = t.clamp(0.0, 1.0);
    switch (type) {
      case EasingType.linear:
        return x;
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
        // Snappy editorial deceleration (quartic out)
        final inv = 1.0 - x;
        return 1.0 - inv * inv * inv * inv;
      case EasingType.bounce:
        return _bounceOut(x);
      case EasingType.elastic:
        return _elasticOut(x);
    }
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
