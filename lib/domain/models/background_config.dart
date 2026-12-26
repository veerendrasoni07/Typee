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

enum BackgroundPatternType {
  none('None'),
  grid('Studio Grid'),
  dots('Dot Matrix'),
  diagonal('Diagonal'),
  scanlines('Scanlines'),
  noise('Film Grain');

  final String label;
  const BackgroundPatternType(this.label);

  static BackgroundPatternType fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return BackgroundPatternType.none;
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
  final bool animatedGradient;
  final double gradientSpeed;
  final double radialCenterX;
  final double radialCenterY;
  final String? imagePath;
  final ImageFitMode imageFit;
  final double imageScale;
  final double imageOffsetX;
  final double imageOffsetY;
  final int overlayColorValue;
  final double overlayOpacity;
  final BackgroundPatternType patternType;
  final double patternOpacity;
  final int patternColorValue;
  final double patternScale;

  const BackgroundConfig({
    this.type = BackgroundType.linearGradient,
    this.solidColorValue = 0xFF0E0E14,
    this.gradientColors = const [0xFF0F0C1D, 0xFF1A1132, 0xFF0A0A0F],
    this.gradientAngleDeg = 135.0,
    this.animatedGradient = false,
    this.gradientSpeed = 1.0,
    this.radialCenterX = 0.5,
    this.radialCenterY = 0.45,
    this.imagePath,
    this.imageFit = ImageFitMode.cover,
    this.imageScale = 1.0,
    this.imageOffsetX = 0.0,
    this.imageOffsetY = 0.0,
    this.overlayColorValue = 0xFF000000,
    this.overlayOpacity = 0.35,
    this.patternType = BackgroundPatternType.none,
    this.patternOpacity = 0.14,
    this.patternColorValue = 0xFFFFFFFF,
    this.patternScale = 1.0,
  });

  BackgroundConfig copyWith({
    BackgroundType? type,
    int? solidColorValue,
    List<int>? gradientColors,
    double? gradientAngleDeg,
    bool? animatedGradient,
    double? gradientSpeed,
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
    BackgroundPatternType? patternType,
    double? patternOpacity,
    int? patternColorValue,
    double? patternScale,
  }) {
    final safeColors = (gradientColors ?? this.gradientColors);
    return BackgroundConfig(
      type: type ?? this.type,
      solidColorValue: solidColorValue ?? this.solidColorValue,
      gradientColors: safeColors.length >= 2
          ? safeColors
          : const [0xFF0F0C1D, 0xFF1A1132],
      gradientAngleDeg: (gradientAngleDeg ?? this.gradientAngleDeg) % 360.0,
      animatedGradient: animatedGradient ?? this.animatedGradient,
      gradientSpeed: (gradientSpeed ?? this.gradientSpeed).clamp(0.2, 3.0),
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
      patternType: patternType ?? this.patternType,
      patternOpacity: (patternOpacity ?? this.patternOpacity).clamp(0.0, 0.8),
      patternColorValue: patternColorValue ?? this.patternColorValue,
      patternScale: (patternScale ?? this.patternScale).clamp(0.4, 3.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'solidColorValue': solidColorValue,
        'gradientColors': gradientColors,
        'gradientAngleDeg': gradientAngleDeg,
        'animatedGradient': animatedGradient,
        'gradientSpeed': gradientSpeed,
        'radialCenterX': radialCenterX,
        'radialCenterY': radialCenterY,
        'imagePath': imagePath,
        'imageFit': imageFit.name,
        'imageScale': imageScale,
        'imageOffsetX': imageOffsetX,
        'imageOffsetY': imageOffsetY,
        'overlayColorValue': overlayColorValue,
        'overlayOpacity': overlayOpacity,
        'patternType': patternType.name,
        'patternOpacity': patternOpacity,
        'patternColorValue': patternColorValue,
        'patternScale': patternScale,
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
      animatedGradient: (json['animatedGradient'] as bool?) ?? false,
      gradientSpeed:
          ((json['gradientSpeed'] as num?)?.toDouble() ?? 1.0).clamp(0.2, 3.0),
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
      patternType: BackgroundPatternType.fromName(json['patternType'] as String?),
      patternOpacity: ((json['patternOpacity'] as num?)?.toDouble() ?? 0.14)
          .clamp(0.0, 0.8),
      patternColorValue: (json['patternColorValue'] as int?) ?? 0xFFFFFFFF,
      patternScale:
          ((json['patternScale'] as num?)?.toDouble() ?? 1.0).clamp(0.4, 3.0),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is BackgroundConfig &&
        other.type == type &&
        other.solidColorValue == solidColorValue &&
        listEquals(other.gradientColors, gradientColors) &&
        other.gradientAngleDeg == gradientAngleDeg &&
        other.animatedGradient == animatedGradient &&
        other.gradientSpeed == gradientSpeed &&
        other.radialCenterX == radialCenterX &&
        other.radialCenterY == radialCenterY &&
        other.imagePath == imagePath &&
        other.imageFit == imageFit &&
        other.imageScale == imageScale &&
        other.imageOffsetX == imageOffsetX &&
        other.imageOffsetY == imageOffsetY &&
        other.overlayColorValue == overlayColorValue &&
        other.overlayOpacity == overlayOpacity &&
        other.patternType == patternType &&
        other.patternOpacity == patternOpacity &&
        other.patternColorValue == patternColorValue &&
        other.patternScale == patternScale;
  }

  @override
  int get hashCode => Object.hashAll([
        type,
        solidColorValue,
        Object.hashAll(gradientColors),
        gradientAngleDeg,
        animatedGradient,
        gradientSpeed,
        radialCenterX,
        radialCenterY,
        imagePath,
        imageFit,
        imageScale,
        imageOffsetX,
        imageOffsetY,
        overlayColorValue,
        overlayOpacity,
        patternType,
        patternOpacity,
        patternColorValue,
        patternScale,
      ]);
}
