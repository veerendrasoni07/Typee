import 'package:flutter/foundation.dart';

enum MaskShapeType {
  none('None'),
  rectangle('Rectangle'),
  circle('Circle'),
  ellipse('Ellipse'),
  customPath('Custom Path'),
  textMask('Text Mask'),
  imageMask('Image Mask');

  final String label;
  const MaskShapeType(this.label);

  static MaskShapeType fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return MaskShapeType.none;
  }
}

class NormalizedPoint {
  final double x;
  final double y;

  const NormalizedPoint(this.x, this.y);

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory NormalizedPoint.fromJson(Map<String, dynamic> json) {
    return NormalizedPoint(
      (json['x'] as num?)?.toDouble() ?? 0.5,
      (json['y'] as num?)?.toDouble() ?? 0.5,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NormalizedPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class MaskConfig {
  final MaskShapeType type;
  final double x; // Normalized 0..1 relative to canvas
  final double y;
  final double width; // Normalized fraction of canvas width
  final double height; // Normalized fraction of canvas height
  final double rotationDeg;
  final double cornerRadius;
  final double feather; // 0..40 px
  final bool inverted;
  final double progress; // 0..1 scale/reveal factor
  final List<NormalizedPoint> customPoints;
  final String maskText;
  final String? maskImagePath;

  const MaskConfig({
    this.type = MaskShapeType.none,
    this.x = 0.5,
    this.y = 0.5,
    this.width = 0.72,
    this.height = 0.42,
    this.rotationDeg = 0.0,
    this.cornerRadius = 24.0,
    this.feather = 0.0,
    this.inverted = false,
    this.progress = 1.0,
    this.customPoints = const [
      NormalizedPoint(0.5, 0.15),
      NormalizedPoint(0.85, 0.5),
      NormalizedPoint(0.5, 0.85),
      NormalizedPoint(0.15, 0.5),
    ],
    this.maskText = 'MASK',
    this.maskImagePath,
  });

  MaskConfig copyWith({
    MaskShapeType? type,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotationDeg,
    double? cornerRadius,
    double? feather,
    bool? inverted,
    double? progress,
    List<NormalizedPoint>? customPoints,
    String? maskText,
    String? maskImagePath,
    bool clearMaskImage = false,
  }) {
    return MaskConfig(
      type: type ?? this.type,
      x: (x ?? this.x).clamp(0.0, 1.0),
      y: (y ?? this.y).clamp(0.0, 1.0),
      width: (width ?? this.width).clamp(0.05, 1.5),
      height: (height ?? this.height).clamp(0.05, 1.5),
      rotationDeg: (rotationDeg ?? this.rotationDeg) % 360.0,
      cornerRadius: (cornerRadius ?? this.cornerRadius).clamp(0.0, 200.0),
      feather: (feather ?? this.feather).clamp(0.0, 40.0),
      inverted: inverted ?? this.inverted,
      progress: (progress ?? this.progress).clamp(0.0, 1.0),
      customPoints: customPoints ?? this.customPoints,
      maskText: maskText ?? this.maskText,
      maskImagePath:
          clearMaskImage ? null : (maskImagePath ?? this.maskImagePath),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'rotationDeg': rotationDeg,
        'cornerRadius': cornerRadius,
        'feather': feather,
        'inverted': inverted,
        'progress': progress,
        'customPoints': customPoints.map((e) => e.toJson()).toList(),
        'maskText': maskText,
        'maskImagePath': maskImagePath,
      };

  factory MaskConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MaskConfig();
    final rawPts = json['customPoints'];
    final pts = <NormalizedPoint>[];
    if (rawPts is List) {
      for (final p in rawPts) {
        if (p is Map) {
          pts.add(NormalizedPoint.fromJson(Map<String, dynamic>.from(p)));
        }
      }
    }
    return MaskConfig(
      type: MaskShapeType.fromName(json['type'] as String?),
      x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
      width: ((json['width'] as num?)?.toDouble() ?? 0.72).clamp(0.05, 1.5),
      height: ((json['height'] as num?)?.toDouble() ?? 0.42).clamp(0.05, 1.5),
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0) % 360.0,
      cornerRadius:
          ((json['cornerRadius'] as num?)?.toDouble() ?? 24.0).clamp(0.0, 200.0),
      feather: ((json['feather'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 40.0),
      inverted: (json['inverted'] as bool?) ?? false,
      progress: ((json['progress'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0),
      customPoints:
          pts.length >= 3 ? pts : const MaskConfig().customPoints,
      maskText: (json['maskText'] as String?) ?? 'MASK',
      maskImagePath: json['maskImagePath'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MaskConfig &&
        other.type == type &&
        other.x == x &&
        other.y == y &&
        other.width == width &&
        other.height == height &&
        other.rotationDeg == rotationDeg &&
        other.cornerRadius == cornerRadius &&
        other.feather == feather &&
        other.inverted == inverted &&
        other.progress == progress &&
        listEquals(other.customPoints, customPoints) &&
        other.maskText == maskText &&
        other.maskImagePath == maskImagePath;
  }

  @override
  int get hashCode => Object.hash(
        type,
        x,
        y,
        width,
        height,
        rotationDeg,
        cornerRadius,
        feather,
        inverted,
        progress,
        Object.hashAll(customPoints),
        maskText,
        maskImagePath,
      );
}
