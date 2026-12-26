import 'package:flutter/foundation.dart';
import 'package:typemotion/domain/models/animation_preset.dart';

class CubicBezierPoints {
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const CubicBezierPoints({
    this.x1 = 0.25,
    this.y1 = 0.1,
    this.x2 = 0.25,
    this.y2 = 1.0,
  });

  CubicBezierPoints copyWith({
    double? x1,
    double? y1,
    double? x2,
    double? y2,
  }) {
    return CubicBezierPoints(
      x1: (x1 ?? this.x1).clamp(0.0, 1.0),
      y1: (y1 ?? this.y1).clamp(-0.6, 1.6),
      x2: (x2 ?? this.x2).clamp(0.0, 1.0),
      y2: (y2 ?? this.y2).clamp(-0.6, 1.6),
    );
  }

  /// Deterministic cubic Bezier Y(t) solver using binary search on X(s) = t.
  double evaluate(double t) {
    final x = t.clamp(0.0, 1.0);
    if (x == 0.0 || x == 1.0) return x;
    double lo = 0.0;
    double hi = 1.0;
    double s = x;
    for (int i = 0; i < 16; i++) {
      s = (lo + hi) * 0.5;
      final cx = _bezierCoord(s, x1, x2);
      if ((cx - x).abs() < 1e-5) break;
      if (cx < x) {
        lo = s;
      } else {
        hi = s;
      }
    }
    return _bezierCoord(s, y1, y2);
  }

  static double _bezierCoord(double s, double p1, double p2) {
    final inv = 1.0 - s;
    return 3.0 * inv * inv * s * p1 + 3.0 * inv * s * s * p2 + s * s * s;
  }

  Map<String, dynamic> toJson() => {
        'x1': x1,
        'y1': y1,
        'x2': x2,
        'y2': y2,
      };

  factory CubicBezierPoints.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CubicBezierPoints();
    return CubicBezierPoints(
      x1: ((json['x1'] as num?)?.toDouble() ?? 0.25).clamp(0.0, 1.0),
      y1: ((json['y1'] as num?)?.toDouble() ?? 0.1).clamp(-0.6, 1.6),
      x2: ((json['x2'] as num?)?.toDouble() ?? 0.25).clamp(0.0, 1.0),
      y2: ((json['y2'] as num?)?.toDouble() ?? 1.0).clamp(-0.6, 1.6),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CubicBezierPoints &&
        other.x1 == x1 &&
        other.y1 == y1 &&
        other.x2 == x2 &&
        other.y2 == y2;
  }

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);
}

enum AnimatableProperty {
  x('Position X', isColor: false, min: 0.0, max: 1.0),
  y('Position Y', isColor: false, min: 0.0, max: 1.0),
  scaleX('Scale X', isColor: false, min: 0.05, max: 4.0),
  scaleY('Scale Y', isColor: false, min: 0.05, max: 4.0),
  rotationDeg('Rotation', isColor: false, min: -360.0, max: 360.0),
  opacity('Opacity', isColor: false, min: 0.0, max: 1.0),
  fillColor('Fill Color', isColor: true, min: 0, max: 0xFFFFFFFF),
  strokeColor('Stroke Color', isColor: true, min: 0, max: 0xFFFFFFFF),
  strokeWidth('Stroke Width', isColor: false, min: 0.0, max: 32.0),
  blur('Blur', isColor: false, min: 0.0, max: 40.0),
  shadowBlur('Shadow Blur', isColor: false, min: 0.0, max: 60.0),
  letterSpacing('Tracking', isColor: false, min: -10.0, max: 40.0),
  maskProgress('Mask Reveal', isColor: false, min: 0.0, max: 1.0),
  extrusionDepth('2.5D Depth', isColor: false, min: 0.0, max: 30.0),
  gradientShift('Gradient Shift', isColor: false, min: 0.0, max: 1.0);

  final String label;
  final bool isColor;
  final double min;
  final double max;

  const AnimatableProperty(
    this.label, {
    required this.isColor,
    required this.min,
    required this.max,
  });

  static AnimatableProperty fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return AnimatableProperty.opacity;
  }
}

class Keyframe {
  final String id;
  final double timeSec;
  final double value;
  final EasingType easing;
  final CubicBezierPoints? bezier;
  final bool hold;

  const Keyframe({
    required this.id,
    required this.timeSec,
    required this.value,
    this.easing = EasingType.easeOut,
    this.bezier,
    this.hold = false,
  });

  Keyframe copyWith({
    String? id,
    double? timeSec,
    double? value,
    EasingType? easing,
    CubicBezierPoints? bezier,
    bool? hold,
  }) {
    return Keyframe(
      id: id ?? this.id,
      timeSec: (timeSec ?? this.timeSec).clamp(0.0, 60.0),
      value: value ?? this.value,
      easing: easing ?? this.easing,
      bezier: bezier ?? this.bezier,
      hold: hold ?? this.hold,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'timeSec': timeSec,
        'value': value,
        'easing': easing.name,
        'bezier': bezier?.toJson(),
        'hold': hold,
      };

  factory Keyframe.fromJson(Map<String, dynamic> json) {
    return Keyframe(
      id: (json['id'] as String?) ?? 'kf_${DateTime.now().microsecondsSinceEpoch}',
      timeSec: ((json['timeSec'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 60.0),
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      easing: EasingType.fromName(json['easing'] as String?),
      bezier: json['bezier'] is Map
          ? CubicBezierPoints.fromJson(
              Map<String, dynamic>.from(json['bezier'] as Map),
            )
          : null,
      hold: (json['hold'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is Keyframe &&
        other.id == id &&
        other.timeSec == timeSec &&
        other.value == value &&
        other.easing == easing &&
        other.bezier == bezier &&
        other.hold == hold;
  }

  @override
  int get hashCode => Object.hash(id, timeSec, value, easing, bezier, hold);
}

class PropertyTrack {
  final AnimatableProperty property;
  final List<Keyframe> keyframes;

  const PropertyTrack({
    required this.property,
    required this.keyframes,
  });

  List<Keyframe> get sortedKeyframes {
    final copy = List<Keyframe>.from(keyframes)
      ..sort((a, b) => a.timeSec.compareTo(b.timeSec));
    return copy;
  }

  PropertyTrack upsertKeyframe(Keyframe kf) {
    final next = List<Keyframe>.from(keyframes);
    final idx = next.indexWhere((e) => e.id == kf.id);
    if (idx >= 0) {
      next[idx] = kf;
    } else {
      next.add(kf);
    }
    next.sort((a, b) => a.timeSec.compareTo(b.timeSec));
    return PropertyTrack(property: property, keyframes: next);
  }

  PropertyTrack removeKeyframe(String keyframeId) {
    final next = keyframes.where((e) => e.id != keyframeId).toList();
    return PropertyTrack(property: property, keyframes: next);
  }

  Map<String, dynamic> toJson() => {
        'property': property.name,
        'keyframes': sortedKeyframes.map((e) => e.toJson()).toList(),
      };

  factory PropertyTrack.fromJson(Map<String, dynamic> json) {
    final rawList = json['keyframes'];
    final kfs = <Keyframe>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          kfs.add(Keyframe.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    kfs.sort((a, b) => a.timeSec.compareTo(b.timeSec));
    return PropertyTrack(
      property: AnimatableProperty.fromName(json['property'] as String?),
      keyframes: kfs,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PropertyTrack &&
        other.property == property &&
        listEquals(other.keyframes, keyframes);
  }

  @override
  int get hashCode => Object.hash(property, Object.hashAll(keyframes));
}

class SpringConfig {
  final bool enabled;
  final double stiffness; // 50 .. 400
  final double damping; // 4 .. 35

  const SpringConfig({
    this.enabled = false,
    this.stiffness = 180.0,
    this.damping = 14.0,
  });

  SpringConfig copyWith({bool? enabled, double? stiffness, double? damping}) {
    return SpringConfig(
      enabled: enabled ?? this.enabled,
      stiffness: (stiffness ?? this.stiffness).clamp(40.0, 500.0),
      damping: (damping ?? this.damping).clamp(2.0, 40.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'stiffness': stiffness,
        'damping': damping,
      };

  factory SpringConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SpringConfig();
    return SpringConfig(
      enabled: (json['enabled'] as bool?) ?? false,
      stiffness:
          ((json['stiffness'] as num?)?.toDouble() ?? 180.0).clamp(40.0, 500.0),
      damping:
          ((json['damping'] as num?)?.toDouble() ?? 14.0).clamp(2.0, 40.0),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SpringConfig &&
        other.enabled == enabled &&
        other.stiffness == stiffness &&
        other.damping == damping;
  }

  @override
  int get hashCode => Object.hash(enabled, stiffness, damping);
}
