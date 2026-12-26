import 'package:flutter/foundation.dart';

enum BackgroundType {
  solid('Solid'),
  linearGradient('Linear'),
  radialGradient('Radial'),
  image('Image');

  final String label;
  const BackgroundType(this.label);

  static BackgroundType fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return BackgroundType.solid;
  }
}

enum ImageFitMode {
  cover('Fill'),
  contain('Fit');

  final String label;
  const ImageFitMode(this.label);

  static ImageFitMode fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return ImageFitMode.cover;
  }
}

class BackgroundConfig {
  final BackgroundType type;
  final int solidColorValue;
  final List<int> gradientColors;
  final double gradientAngleDeg;
  final double radialCenterX;
  final double radialCenterY;
  final String? imagePath;
  final ImageFitMode imageFit;
  final double imageScale;
  final double imageOffsetX;
  final double imageOffsetY;
  final int overlayColorValue;
  final double overlayOpacity;

  const BackgroundConfig({
    this.type = BackgroundType.linearGradient,
    this.solidColorValue = 0xFF0E0E14,
    this.gradientColors = const [0xFF0F0C1D, 0xFF1A1132, 0xFF0A0A0F],
    this.gradientAngleDeg = 135.0,
    this.radialCenterX = 0.5,
    this.radialCenterY = 0.45,
    this.imagePath,
    this.imageFit = ImageFitMode.cover,
    this.imageScale = 1.0,
    this.imageOffsetX = 0.0,
    this.imageOffsetY = 0.0,
    this.overlayColorValue = 0xFF000000,
    this.overlayOpacity = 0.35,
  });

  BackgroundConfig copyWith({
    BackgroundType? type,
    int? solidColorValue,
    List<int>? gradientColors,
    double? gradientAngleDeg,
    double? radialCenterX,
    double? radialCenterY,
    String? imagePath,
    bool clearImagePath = false,
    ImageFitMode? imageFit,
    double? imageScale,
    double? imageOffsetX,
    double? imageOffsetY,
    int? overlayColorValue,
    double? overlayOpacity,
  }) {
    final safeColors = (gradientColors ?? this.gradientColors);
    return BackgroundConfig(
      type: type ?? this.type,
      solidColorValue: solidColorValue ?? this.solidColorValue,
      gradientColors: safeColors.length >= 2
          ? safeColors
          : const [0xFF0F0C1D, 0xFF1A1132],
      gradientAngleDeg: (gradientAngleDeg ?? this.gradientAngleDeg) % 360.0,
      radialCenterX: (radialCenterX ?? this.radialCenterX).clamp(0.0, 1.0),
      radialCenterY: (radialCenterY ?? this.radialCenterY).clamp(0.0, 1.0),
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      imageFit: imageFit ?? this.imageFit,
      imageScale: (imageScale ?? this.imageScale).clamp(0.5, 3.0),
      imageOffsetX: (imageOffsetX ?? this.imageOffsetX).clamp(-1.0, 1.0),
      imageOffsetY: (imageOffsetY ?? this.imageOffsetY).clamp(-1.0, 1.0),
      overlayColorValue: overlayColorValue ?? this.overlayColorValue,
      overlayOpacity:
          (overlayOpacity ?? this.overlayOpacity).clamp(0.0, 0.9),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'solidColorValue': solidColorValue,
        'gradientColors': gradientColors,
        'gradientAngleDeg': gradientAngleDeg,
        'radialCenterX': radialCenterX,
        'radialCenterY': radialCenterY,
        'imagePath': imagePath,
        'imageFit': imageFit.name,
        'imageScale': imageScale,
        'imageOffsetX': imageOffsetX,
        'imageOffsetY': imageOffsetY,
        'overlayColorValue': overlayColorValue,
        'overlayOpacity': overlayOpacity,
      };

  factory BackgroundConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BackgroundConfig();
    final rawColors = json['gradientColors'];
    List<int> parsedColors = const [0xFF0F0C1D, 0xFF1A1132, 0xFF0A0A0F];
    if (rawColors is List && rawColors.length >= 2) {
      parsedColors = rawColors.whereType<num>().map((e) => e.toInt()).toList();
      if (parsedColors.length < 2) {
        parsedColors = const [0xFF0F0C1D, 0xFF1A1132];
      }
    }
    return BackgroundConfig(
      type: BackgroundType.fromName(json['type'] as String?),
      solidColorValue: (json['solidColorValue'] as int?) ?? 0xFF0E0E14,
      gradientColors: parsedColors,
      gradientAngleDeg:
          ((json['gradientAngleDeg'] as num?)?.toDouble() ?? 135.0) % 360.0,
      radialCenterX: ((json['radialCenterX'] as num?)?.toDouble() ?? 0.5)
          .clamp(0.0, 1.0),
      radialCenterY: ((json['radialCenterY'] as num?)?.toDouble() ?? 0.45)
          .clamp(0.0, 1.0),
      imagePath: json['imagePath'] as String?,
      imageFit: ImageFitMode.fromName(json['imageFit'] as String?),
      imageScale:
          ((json['imageScale'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 3.0),
      imageOffsetX:
          ((json['imageOffsetX'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
      imageOffsetY:
          ((json['imageOffsetY'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
      overlayColorValue: (json['overlayColorValue'] as int?) ?? 0xFF000000,
      overlayOpacity: ((json['overlayOpacity'] as num?)?.toDouble() ?? 0.35)
          .clamp(0.0, 0.9),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is BackgroundConfig &&
        other.type == type &&
        other.solidColorValue == solidColorValue &&
        listEquals(other.gradientColors, gradientColors) &&
        other.gradientAngleDeg == gradientAngleDeg &&
        other.radialCenterX == radialCenterX &&
        other.radialCenterY == radialCenterY &&
        other.imagePath == imagePath &&
        other.imageFit == imageFit &&
        other.imageScale == imageScale &&
        other.imageOffsetX == imageOffsetX &&
        other.imageOffsetY == imageOffsetY &&
        other.overlayColorValue == overlayColorValue &&
        other.overlayOpacity == overlayOpacity;
  }

  @override
  int get hashCode => Object.hash(
        type,
        solidColorValue,
        Object.hashAll(gradientColors),
        gradientAngleDeg,
        radialCenterX,
        radialCenterY,
        imagePath,
        imageFit,
        imageScale,
        imageOffsetX,
        imageOffsetY,
        overlayColorValue,
        overlayOpacity,
      );
}
