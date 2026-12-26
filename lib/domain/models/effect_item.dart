enum EffectType {
  gaussianBlur('Gaussian Blur', isEssential: true),
  dropShadow('Drop Shadow', isEssential: true),
  glow('Outer Glow', isEssential: true),
  colorOverlay('Color Overlay', isEssential: true),
  gradientOverlay('Gradient Overlay', isEssential: true),
  colorAdjust('Color Adjust', isEssential: true),
  rgbSplit('RGB Split', isEssential: false),
  chromaticAberration('Chromatic Aberration', isEssential: false),
  glitch('Digital Glitch', isEssential: false),
  noise('Film Noise', isEssential: false),
  pixelation('Pixelation', isEssential: false),
  motionTrail('Motion Trails', isEssential: false),
  lightStreaks('Light Streaks', isEssential: false),
  vignette('Vignette', isEssential: false),
  liquidDistortion('Wave Distortion', isEssential: false);

  final String label;
  final bool isEssential;
  const EffectType(this.label, {required this.isEssential});

  static EffectType fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return EffectType.gaussianBlur;
  }
}

class EffectItem {
  final String id;
  final EffectType type;
  final bool enabled;
  final double intensity; // 0.0 .. 2.0
  final double radius; // 0.0 .. 60.0
  final double angleDeg;
  final int colorValue;
  final int secondaryColorValue;
  final double blendAmount; // 0.0 .. 1.0
  final bool animated;
  final double speed;

  const EffectItem({
    required this.id,
    required this.type,
    this.enabled = true,
    this.intensity = 0.75,
    this.radius = 12.0,
    this.angleDeg = 45.0,
    this.colorValue = 0xFF8B5CF6,
    this.secondaryColorValue = 0xFF38BDF8,
    this.blendAmount = 0.65,
    this.animated = false,
    this.speed = 1.0,
  });

  EffectItem copyWith({
    String? id,
    EffectType? type,
    bool? enabled,
    double? intensity,
    double? radius,
    double? angleDeg,
    int? colorValue,
    int? secondaryColorValue,
    double? blendAmount,
    bool? animated,
    double? speed,
  }) {
    return EffectItem(
      id: id ?? this.id,
      type: type ?? this.type,
      enabled: enabled ?? this.enabled,
      intensity: (intensity ?? this.intensity).clamp(0.0, 2.0),
      radius: (radius ?? this.radius).clamp(0.0, 60.0),
      angleDeg: (angleDeg ?? this.angleDeg) % 360.0,
      colorValue: colorValue ?? this.colorValue,
      secondaryColorValue: secondaryColorValue ?? this.secondaryColorValue,
      blendAmount: (blendAmount ?? this.blendAmount).clamp(0.0, 1.0),
      animated: animated ?? this.animated,
      speed: (speed ?? this.speed).clamp(0.2, 3.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'enabled': enabled,
        'intensity': intensity,
        'radius': radius,
        'angleDeg': angleDeg,
        'colorValue': colorValue,
        'secondaryColorValue': secondaryColorValue,
        'blendAmount': blendAmount,
        'animated': animated,
        'speed': speed,
      };

  factory EffectItem.fromJson(Map<String, dynamic> json) {
    return EffectItem(
      id: (json['id'] as String?) ?? 'fx_${DateTime.now().microsecondsSinceEpoch}',
      type: EffectType.fromName(json['type'] as String?),
      enabled: (json['enabled'] as bool?) ?? true,
      intensity:
          ((json['intensity'] as num?)?.toDouble() ?? 0.75).clamp(0.0, 2.0),
      radius: ((json['radius'] as num?)?.toDouble() ?? 12.0).clamp(0.0, 60.0),
      angleDeg: ((json['angleDeg'] as num?)?.toDouble() ?? 45.0) % 360.0,
      colorValue: (json['colorValue'] as int?) ?? 0xFF8B5CF6,
      secondaryColorValue: (json['secondaryColorValue'] as int?) ?? 0xFF38BDF8,
      blendAmount:
          ((json['blendAmount'] as num?)?.toDouble() ?? 0.65).clamp(0.0, 1.0),
      animated: (json['animated'] as bool?) ?? false,
      speed: ((json['speed'] as num?)?.toDouble() ?? 1.0).clamp(0.2, 3.0),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EffectItem &&
        other.id == id &&
        other.type == type &&
        other.enabled == enabled &&
        other.intensity == intensity &&
        other.radius == radius &&
        other.angleDeg == angleDeg &&
        other.colorValue == colorValue &&
        other.secondaryColorValue == secondaryColorValue &&
        other.blendAmount == blendAmount &&
        other.animated == animated &&
        other.speed == speed;
  }

  @override
  int get hashCode => Object.hash(
        id,
        type,
        enabled,
        intensity,
        radius,
        angleDeg,
        colorValue,
        secondaryColorValue,
        blendAmount,
        animated,
        speed,
      );
}
