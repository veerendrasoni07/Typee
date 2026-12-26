enum AnimationCategory {
  entrance('Entrance'),
  exit('Exit'),
  continuous('Continuous'),
  advanced('Advanced');

  final String label;
  const AnimationCategory(this.label);
}

enum EasingType {
  linear('Linear'),
  easeIn('Ease In'),
  easeOut('Ease Out'),
  easeInOut('Ease In Out'),
  easeInQuad('In Quad'),
  easeOutQuad('Out Quad'),
  easeInOutQuad('InOut Quad'),
  cubic('Cubic'),
  back('Back'),
  bounce('Bounce'),
  elastic('Elastic'),
  customBezier('Custom Bezier');

  final String label;
  const EasingType(this.label);

  static EasingType fromName(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return EasingType.easeOut;
  }
}

enum PlaybackLoopMode {
  once('Once'),
  loop('Loop'),
  pingPong('Ping-Pong'),
  reverse('Reverse');

  final String label;
  const PlaybackLoopMode(this.label);

  static PlaybackLoopMode fromName(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return PlaybackLoopMode.once;
  }
}

enum AnimationDirection {
  up('Up'),
  down('Down'),
  left('Left'),
  right('Right');

  final String label;
  const AnimationDirection(this.label);

  static AnimationDirection fromName(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return AnimationDirection.up;
  }
}

class AnimationPresetMeta {
  final String id;
  final String name;
  final AnimationCategory category;
  final String description;
  final double defaultDurationSec;
  final bool supportsDirection;
  final bool supportsStagger;
  final bool supportsIntensity;
  final bool supportsSpeed;

  const AnimationPresetMeta({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    this.defaultDurationSec = 0.85,
    this.supportsDirection = false,
    this.supportsStagger = false,
    this.supportsIntensity = true,
    this.supportsSpeed = false,
  });
}

class AnimationConfig {
  final String entranceId;
  final String exitId;
  final String continuousId;
  final EasingType easing;
  final double intensity; // 0.2 .. 2.0
  final double speed; // 0.5 .. 2.5 (for continuous)
  final double staggerIntervalSec; // 0.02 .. 0.18
  final AnimationDirection direction;

  const AnimationConfig({
    this.entranceId = 'slide_up',
    this.exitId = 'fade_out',
    this.continuousId = 'none',
    this.easing = EasingType.easeOut,
    this.intensity = 1.0,
    this.speed = 1.0,
    this.staggerIntervalSec = 0.06,
    this.direction = AnimationDirection.up,
  });

  AnimationConfig copyWith({
    String? entranceId,
    String? exitId,
    String? continuousId,
    EasingType? easing,
    double? intensity,
    double? speed,
    double? staggerIntervalSec,
    AnimationDirection? direction,
  }) {
    return AnimationConfig(
      entranceId: entranceId ?? this.entranceId,
      exitId: exitId ?? this.exitId,
      continuousId: continuousId ?? this.continuousId,
      easing: easing ?? this.easing,
      intensity: (intensity ?? this.intensity).clamp(0.2, 2.0),
      speed: (speed ?? this.speed).clamp(0.3, 3.0),
      staggerIntervalSec:
          (staggerIntervalSec ?? this.staggerIntervalSec).clamp(0.01, 0.25),
      direction: direction ?? this.direction,
    );
  }

  Map<String, dynamic> toJson() => {
        'entranceId': entranceId,
        'exitId': exitId,
        'continuousId': continuousId,
        'easing': easing.name,
        'intensity': intensity,
        'speed': speed,
        'staggerIntervalSec': staggerIntervalSec,
        'direction': direction.name,
      };

  factory AnimationConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AnimationConfig();
    return AnimationConfig(
      entranceId: (json['entranceId'] as String?) ?? 'slide_up',
      exitId: (json['exitId'] as String?) ?? 'fade_out',
      continuousId: (json['continuousId'] as String?) ?? 'none',
      easing: EasingType.fromName(json['easing'] as String?),
      intensity: ((json['intensity'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.2, 2.0),
      speed: ((json['speed'] as num?)?.toDouble() ?? 1.0).clamp(0.3, 3.0),
      staggerIntervalSec:
          ((json['staggerIntervalSec'] as num?)?.toDouble() ?? 0.06)
              .clamp(0.01, 0.25),
      direction: AnimationDirection.fromName(json['direction'] as String?),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AnimationConfig &&
        other.entranceId == entranceId &&
        other.exitId == exitId &&
        other.continuousId == continuousId &&
        other.easing == easing &&
        other.intensity == intensity &&
        other.speed == speed &&
        other.staggerIntervalSec == staggerIntervalSec &&
        other.direction == direction;
  }

  @override
  int get hashCode => Object.hash(
        entranceId,
        exitId,
        continuousId,
        easing,
        intensity,
        speed,
        staggerIntervalSec,
        direction,
      );
}
