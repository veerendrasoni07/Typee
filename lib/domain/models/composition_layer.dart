import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/effect_item.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/domain/models/mask_config.dart';
import 'package:typemotion/domain/models/motion_path.dart';
import 'package:typemotion/domain/models/text_layer.dart';

enum LayerType {
  text('Text'),
  shape('Shape'),
  image('Image'),
  svg('Vector / SVG'),
  group('Group');

  final String label;
  const LayerType(this.label);

  static LayerType fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return LayerType.text;
  }
}

enum LayerBlendMode {
  normal('Normal', BlendMode.srcOver),
  multiply('Multiply', BlendMode.multiply),
  screen('Screen', BlendMode.screen),
  overlay('Overlay', BlendMode.overlay),
  lighten('Lighten', BlendMode.lighten),
  darken('Darken', BlendMode.darken),
  add('Add', BlendMode.plus),
  difference('Difference', BlendMode.difference);

  final String label;
  final BlendMode flutterBlendMode;
  const LayerBlendMode(this.label, this.flutterBlendMode);

  static LayerBlendMode fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return LayerBlendMode.normal;
  }
}

enum ShapeKind {
  rectangle('Rectangle'),
  roundedRect('Rounded'),
  circle('Circle'),
  ellipse('Ellipse'),
  triangle('Triangle'),
  polygon('Polygon'),
  star('Star'),
  line('Line'),
  arrow('Arrow'),
  customPath('Custom Path');

  final String label;
  const ShapeKind(this.label);

  static ShapeKind fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return ShapeKind.roundedRect;
  }
}

enum TextPathMode {
  none('Straight'),
  arc('Curved Arc'),
  wave('Sine Wave'),
  circle('Circle Arc');

  final String label;
  const TextPathMode(this.label);

  static TextPathMode fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return TextPathMode.none;
  }
}

enum StaggerScope {
  layer('Whole Layer'),
  line('Line by Line'),
  word('Word by Word'),
  character('Character by Character');

  final String label;
  const StaggerScope(this.label);

  static StaggerScope fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return StaggerScope.character;
  }
}

enum StaggerSequence {
  forward('Forward'),
  reverse('Reverse'),
  centerOut('Center Out'),
  random('Deterministic Random');

  final String label;
  const StaggerSequence(this.label);

  static StaggerSequence fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return StaggerSequence.forward;
  }
}

class ShapeLayerData {
  final ShapeKind kind;
  final int fillColorValue;
  final bool gradientEnabled;
  final List<int> gradientColors;
  final double gradientAngleDeg;
  final bool strokeEnabled;
  final int strokeColorValue;
  final double strokeWidth;
  final double cornerRadius;
  final int sides; // 3..12 for polygon / star points
  final double innerRadiusRatio; // 0.2..0.85 for star
  final List<NormalizedPoint> customPoints;
  final bool shadowEnabled;
  final int shadowColorValue;
  final double shadowBlur;
  final double shadowOffsetX;
  final double shadowOffsetY;

  const ShapeLayerData({
    this.kind = ShapeKind.roundedRect,
    this.fillColorValue = 0xFF8B5CF6,
    this.gradientEnabled = false,
    this.gradientColors = const [0xFF8B5CF6, 0xFF38BDF8],
    this.gradientAngleDeg = 135.0,
    this.strokeEnabled = false,
    this.strokeColorValue = 0xFFFFFFFF,
    this.strokeWidth = 4.0,
    this.cornerRadius = 28.0,
    this.sides = 5,
    this.innerRadiusRatio = 0.45,
    this.customPoints = const [
      NormalizedPoint(0.5, 0.0),
      NormalizedPoint(1.0, 0.45),
      NormalizedPoint(0.8, 1.0),
      NormalizedPoint(0.2, 1.0),
      NormalizedPoint(0.0, 0.45),
    ],
    this.shadowEnabled = false,
    this.shadowColorValue = 0x99000000,
    this.shadowBlur = 18.0,
    this.shadowOffsetX = 0.0,
    this.shadowOffsetY = 8.0,
  });

  ShapeLayerData copyWith({
    ShapeKind? kind,
    int? fillColorValue,
    bool? gradientEnabled,
    List<int>? gradientColors,
    double? gradientAngleDeg,
    bool? strokeEnabled,
    int? strokeColorValue,
    double? strokeWidth,
    double? cornerRadius,
    int? sides,
    double? innerRadiusRatio,
    List<NormalizedPoint>? customPoints,
    bool? shadowEnabled,
    int? shadowColorValue,
    double? shadowBlur,
    double? shadowOffsetX,
    double? shadowOffsetY,
  }) {
    final safeColors = gradientColors ?? this.gradientColors;
    return ShapeLayerData(
      kind: kind ?? this.kind,
      fillColorValue: fillColorValue ?? this.fillColorValue,
      gradientEnabled: gradientEnabled ?? this.gradientEnabled,
      gradientColors: safeColors.length >= 2
          ? safeColors
          : const [0xFF8B5CF6, 0xFF38BDF8],
      gradientAngleDeg: (gradientAngleDeg ?? this.gradientAngleDeg) % 360.0,
      strokeEnabled: strokeEnabled ?? this.strokeEnabled,
      strokeColorValue: strokeColorValue ?? this.strokeColorValue,
      strokeWidth: (strokeWidth ?? this.strokeWidth).clamp(0.5, 36.0),
      cornerRadius: (cornerRadius ?? this.cornerRadius).clamp(0.0, 240.0),
      sides: (sides ?? this.sides).clamp(3, 12),
      innerRadiusRatio:
          (innerRadiusRatio ?? this.innerRadiusRatio).clamp(0.15, 0.9),
      customPoints: customPoints ?? this.customPoints,
      shadowEnabled: shadowEnabled ?? this.shadowEnabled,
      shadowColorValue: shadowColorValue ?? this.shadowColorValue,
      shadowBlur: (shadowBlur ?? this.shadowBlur).clamp(0.0, 60.0),
      shadowOffsetX: (shadowOffsetX ?? this.shadowOffsetX).clamp(-60.0, 60.0),
      shadowOffsetY: (shadowOffsetY ?? this.shadowOffsetY).clamp(-60.0, 60.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'fillColorValue': fillColorValue,
        'gradientEnabled': gradientEnabled,
        'gradientColors': gradientColors,
        'gradientAngleDeg': gradientAngleDeg,
        'strokeEnabled': strokeEnabled,
        'strokeColorValue': strokeColorValue,
        'strokeWidth': strokeWidth,
        'cornerRadius': cornerRadius,
        'sides': sides,
        'innerRadiusRatio': innerRadiusRatio,
        'customPoints': customPoints.map((e) => e.toJson()).toList(),
        'shadowEnabled': shadowEnabled,
        'shadowColorValue': shadowColorValue,
        'shadowBlur': shadowBlur,
        'shadowOffsetX': shadowOffsetX,
        'shadowOffsetY': shadowOffsetY,
      };

  factory ShapeLayerData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ShapeLayerData();
    final rawColors = json['gradientColors'];
    final colors = rawColors is List
        ? rawColors.whereType<num>().map((e) => e.toInt()).toList()
        : <int>[0xFF8B5CF6, 0xFF38BDF8];
    final rawPts = json['customPoints'];
    final pts = <NormalizedPoint>[];
    if (rawPts is List) {
      for (final p in rawPts) {
        if (p is Map) {
          pts.add(NormalizedPoint.fromJson(Map<String, dynamic>.from(p)));
        }
      }
    }
    return ShapeLayerData(
      kind: ShapeKind.fromName(json['kind'] as String?),
      fillColorValue: (json['fillColorValue'] as int?) ?? 0xFF8B5CF6,
      gradientEnabled: (json['gradientEnabled'] as bool?) ?? false,
      gradientColors: colors.length >= 2
          ? colors
          : const [0xFF8B5CF6, 0xFF38BDF8],
      gradientAngleDeg:
          ((json['gradientAngleDeg'] as num?)?.toDouble() ?? 135.0) % 360.0,
      strokeEnabled: (json['strokeEnabled'] as bool?) ?? false,
      strokeColorValue: (json['strokeColorValue'] as int?) ?? 0xFFFFFFFF,
      strokeWidth:
          ((json['strokeWidth'] as num?)?.toDouble() ?? 4.0).clamp(0.5, 36.0),
      cornerRadius: ((json['cornerRadius'] as num?)?.toDouble() ?? 28.0)
          .clamp(0.0, 240.0),
      sides: ((json['sides'] as num?)?.toInt() ?? 5).clamp(3, 12),
      innerRadiusRatio:
          ((json['innerRadiusRatio'] as num?)?.toDouble() ?? 0.45)
              .clamp(0.15, 0.9),
      customPoints: pts.length >= 3 ? pts : const ShapeLayerData().customPoints,
      shadowEnabled: (json['shadowEnabled'] as bool?) ?? false,
      shadowColorValue: (json['shadowColorValue'] as int?) ?? 0x99000000,
      shadowBlur:
          ((json['shadowBlur'] as num?)?.toDouble() ?? 18.0).clamp(0.0, 60.0),
      shadowOffsetX: ((json['shadowOffsetX'] as num?)?.toDouble() ?? 0.0)
          .clamp(-60.0, 60.0),
      shadowOffsetY: ((json['shadowOffsetY'] as num?)?.toDouble() ?? 8.0)
          .clamp(-60.0, 60.0),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ShapeLayerData &&
        other.kind == kind &&
        other.fillColorValue == fillColorValue &&
        other.gradientEnabled == gradientEnabled &&
        listEquals(other.gradientColors, gradientColors) &&
        other.gradientAngleDeg == gradientAngleDeg &&
        other.strokeEnabled == strokeEnabled &&
        other.strokeColorValue == strokeColorValue &&
        other.strokeWidth == strokeWidth &&
        other.cornerRadius == cornerRadius &&
        other.sides == sides &&
        other.innerRadiusRatio == innerRadiusRatio &&
        listEquals(other.customPoints, customPoints) &&
        other.shadowEnabled == shadowEnabled &&
        other.shadowColorValue == shadowColorValue &&
        other.shadowBlur == shadowBlur &&
        other.shadowOffsetX == shadowOffsetX &&
        other.shadowOffsetY == shadowOffsetY;
  }

  @override
  int get hashCode => Object.hashAll([
        kind,
        fillColorValue,
        gradientEnabled,
        Object.hashAll(gradientColors),
        gradientAngleDeg,
        strokeEnabled,
        strokeColorValue,
        strokeWidth,
        cornerRadius,
        sides,
        innerRadiusRatio,
        Object.hashAll(customPoints),
        shadowEnabled,
        shadowColorValue,
        shadowBlur,
        shadowOffsetX,
        shadowOffsetY,
      ]);
}

class ImageLayerData {
  final String? imagePath;
  final ImageFitMode fitMode;
  final double cornerRadius;
  final double cropLeft;
  final double cropTop;
  final double cropRight;
  final double cropBottom;
  final int tintColorValue;
  final double tintOpacity;

  const ImageLayerData({
    this.imagePath,
    this.fitMode = ImageFitMode.cover,
    this.cornerRadius = 16.0,
    this.cropLeft = 0.0,
    this.cropTop = 0.0,
    this.cropRight = 1.0,
    this.cropBottom = 1.0,
    this.tintColorValue = 0xFF8B5CF6,
    this.tintOpacity = 0.0,
  });

  ImageLayerData copyWith({
    String? imagePath,
    ImageFitMode? fitMode,
    double? cornerRadius,
    double? cropLeft,
    double? cropTop,
    double? cropRight,
    double? cropBottom,
    int? tintColorValue,
    double? tintOpacity,
  }) {
    return ImageLayerData(
      imagePath: imagePath ?? this.imagePath,
      fitMode: fitMode ?? this.fitMode,
      cornerRadius: (cornerRadius ?? this.cornerRadius).clamp(0.0, 200.0),
      cropLeft: (cropLeft ?? this.cropLeft).clamp(0.0, 0.8),
      cropTop: (cropTop ?? this.cropTop).clamp(0.0, 0.8),
      cropRight: (cropRight ?? this.cropRight).clamp(0.2, 1.0),
      cropBottom: (cropBottom ?? this.cropBottom).clamp(0.2, 1.0),
      tintColorValue: tintColorValue ?? this.tintColorValue,
      tintOpacity: (tintOpacity ?? this.tintOpacity).clamp(0.0, 0.9),
    );
  }

  Map<String, dynamic> toJson() => {
        'imagePath': imagePath,
        'fitMode': fitMode.name,
        'cornerRadius': cornerRadius,
        'cropLeft': cropLeft,
        'cropTop': cropTop,
        'cropRight': cropRight,
        'cropBottom': cropBottom,
        'tintColorValue': tintColorValue,
        'tintOpacity': tintOpacity,
      };

  factory ImageLayerData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ImageLayerData();
    return ImageLayerData(
      imagePath: json['imagePath'] as String?,
      fitMode: ImageFitMode.fromName(json['fitMode'] as String?),
      cornerRadius:
          ((json['cornerRadius'] as num?)?.toDouble() ?? 16.0).clamp(0.0, 200.0),
      cropLeft:
          ((json['cropLeft'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.8),
      cropTop: ((json['cropTop'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.8),
      cropRight:
          ((json['cropRight'] as num?)?.toDouble() ?? 1.0).clamp(0.2, 1.0),
      cropBottom:
          ((json['cropBottom'] as num?)?.toDouble() ?? 1.0).clamp(0.2, 1.0),
      tintColorValue: (json['tintColorValue'] as int?) ?? 0xFF8B5CF6,
      tintOpacity:
          ((json['tintOpacity'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.9),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ImageLayerData &&
        other.imagePath == imagePath &&
        other.fitMode == fitMode &&
        other.cornerRadius == cornerRadius &&
        other.cropLeft == cropLeft &&
        other.cropTop == cropTop &&
        other.cropRight == cropRight &&
        other.cropBottom == cropBottom &&
        other.tintColorValue == tintColorValue &&
        other.tintOpacity == tintOpacity;
  }

  @override
  int get hashCode => Object.hash(
        imagePath,
        fitMode,
        cornerRadius,
        cropLeft,
        cropTop,
        cropRight,
        cropBottom,
        tintColorValue,
        tintOpacity,
      );
}

class SvgLayerData {
  final String? assetPath;
  final String? svgContent;
  final String? builtinId;
  final bool tintEnabled;
  final int tintColorValue;

  const SvgLayerData({
    this.assetPath,
    this.svgContent,
    this.builtinId = 'spark_badge',
    this.tintEnabled = false,
    this.tintColorValue = 0xFFFFFFFF,
  });

  SvgLayerData copyWith({
    String? assetPath,
    String? svgContent,
    String? builtinId,
    bool? tintEnabled,
    int? tintColorValue,
  }) {
    return SvgLayerData(
      assetPath: assetPath ?? this.assetPath,
      svgContent: svgContent ?? this.svgContent,
      builtinId: builtinId ?? this.builtinId,
      tintEnabled: tintEnabled ?? this.tintEnabled,
      tintColorValue: tintColorValue ?? this.tintColorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'assetPath': assetPath,
        'svgContent': svgContent,
        'builtinId': builtinId,
        'tintEnabled': tintEnabled,
        'tintColorValue': tintColorValue,
      };

  factory SvgLayerData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SvgLayerData();
    return SvgLayerData(
      assetPath: json['assetPath'] as String?,
      svgContent: json['svgContent'] as String?,
      builtinId: json['builtinId'] as String?,
      tintEnabled: (json['tintEnabled'] as bool?) ?? false,
      tintColorValue: (json['tintColorValue'] as int?) ?? 0xFFFFFFFF,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SvgLayerData &&
        other.assetPath == assetPath &&
        other.svgContent == svgContent &&
        other.builtinId == builtinId &&
        other.tintEnabled == tintEnabled &&
        other.tintColorValue == tintColorValue;
  }

  @override
  int get hashCode =>
      Object.hash(assetPath, svgContent, builtinId, tintEnabled, tintColorValue);
}

/// Unified typed composition node supporting Text, Shape, Image, SVG, and Group layers.
class CompositionLayer {
  final String id;
  final String name;
  final LayerType type;
  final double x; // Normalized 0..1
  final double y; // Normalized 0..1
  final double width; // Normalized fraction of canvas shortSide or width (for shapes/images/svgs)
  final double height;
  final double scaleX;
  final double scaleY;
  final double rotationDeg;
  final double opacity;
  final double anchorX; // -0.5..0.5 relative to layer box (0 = center)
  final double anchorY;
  final bool visible;
  final bool locked;
  final int zIndex;
  final LayerBlendMode blendMode;
  final String? parentId;
  final double startTimeSec;
  final double endTimeSec;
  final PlaybackLoopMode playbackMode;
  final SpringConfig spring;
  final AnimationConfig animation;
  final double entranceDurationSec;
  final double exitDurationSec;
  final double delaySec;
  final List<PropertyTrack> tracks;
  final MotionPathConfig? motionPath;
  final List<EffectItem> effects;
  final MaskConfig mask;

  // Type-specific payloads
  final TextLayer? textData;
  final ShapeLayerData? shapeData;
  final ImageLayerData? imageData;
  final SvgLayerData? svgData;

  const CompositionLayer({
    required this.id,
    required this.name,
    required this.type,
    this.x = 0.5,
    this.y = 0.5,
    this.width = 0.38,
    this.height = 0.24,
    this.scaleX = 1.0,
    this.scaleY = 1.0,
    this.rotationDeg = 0.0,
    this.opacity = 1.0,
    this.anchorX = 0.0,
    this.anchorY = 0.0,
    this.visible = true,
    this.locked = false,
    this.zIndex = 0,
    this.blendMode = LayerBlendMode.normal,
    this.parentId,
    this.startTimeSec = 0.0,
    this.endTimeSec = 4.0,
    this.playbackMode = PlaybackLoopMode.once,
    this.spring = const SpringConfig(),
    this.animation = const AnimationConfig(),
    this.entranceDurationSec = 0.9,
    this.exitDurationSec = 0.65,
    this.delaySec = 0.0,
    this.tracks = const [],
    this.motionPath,
    this.effects = const [],
    this.mask = const MaskConfig(),
    this.textData,
    this.shapeData,
    this.imageData,
    this.svgData,
  });

  factory CompositionLayer.fromTextLayer(
    TextLayer text, {
    String? name,
    int zIndex = 0,
    AnimationConfig animation = const AnimationConfig(),
    double startTimeSec = 0.0,
    double endTimeSec = 4.0,
    double entranceDurationSec = 0.9,
    double exitDurationSec = 0.65,
    double delaySec = 0.0,
  }) {
    final trimmed = text.text.replaceAll('\n', ' ').trim();
    return CompositionLayer(
      id: text.id,
      name: name ??
          (trimmed.isEmpty
              ? 'Text Layer'
              : (trimmed.length > 20
                  ? '${trimmed.substring(0, 20)}…'
                  : trimmed)),
      type: LayerType.text,
      x: text.x,
      y: text.y,
      rotationDeg: text.rotationDeg,
      opacity: text.opacity,
      zIndex: zIndex,
      animation: animation,
      startTimeSec: startTimeSec,
      endTimeSec: endTimeSec,
      entranceDurationSec: entranceDurationSec,
      exitDurationSec: exitDurationSec,
      delaySec: delaySec,
      textData: text,
    );
  }

  PropertyTrack? trackFor(AnimatableProperty property) {
    for (final t in tracks) {
      if (t.property == property) return t;
    }
    return null;
  }

  CompositionLayer upsertTrack(PropertyTrack track) {
    final next = List<PropertyTrack>.from(tracks);
    final idx = next.indexWhere((t) => t.property == track.property);
    if (track.keyframes.isEmpty) {
      if (idx >= 0) next.removeAt(idx);
    } else if (idx >= 0) {
      next[idx] = track;
    } else {
      next.add(track);
    }
    return copyWith(tracks: next);
  }

  CompositionLayer copyWith({
    String? id,
    String? name,
    LayerType? type,
    double? x,
    double? y,
    double? width,
    double? height,
    double? scaleX,
    double? scaleY,
    double? rotationDeg,
    double? opacity,
    double? anchorX,
    double? anchorY,
    bool? visible,
    bool? locked,
    int? zIndex,
    LayerBlendMode? blendMode,
    String? parentId,
    bool clearParent = false,
    double? startTimeSec,
    double? endTimeSec,
    PlaybackLoopMode? playbackMode,
    SpringConfig? spring,
    AnimationConfig? animation,
    double? entranceDurationSec,
    double? exitDurationSec,
    double? delaySec,
    List<PropertyTrack>? tracks,
    MotionPathConfig? motionPath,
    bool clearMotionPath = false,
    List<EffectItem>? effects,
    MaskConfig? mask,
    TextLayer? textData,
    ShapeLayerData? shapeData,
    ImageLayerData? imageData,
    SvgLayerData? svgData,
  }) {
    final nextX = (x ?? this.x).clamp(-0.2, 1.2);
    final nextY = (y ?? this.y).clamp(-0.2, 1.2);
    final nextRot = (rotationDeg ?? this.rotationDeg).clamp(-360.0, 360.0);
    final nextOp = (opacity ?? this.opacity).clamp(0.0, 1.0);
    final syncedText = (textData ?? this.textData)?.copyWith(
      x: nextX.clamp(0.05, 0.95),
      y: nextY.clamp(0.05, 0.95),
      rotationDeg: nextRot.clamp(-180.0, 180.0),
      opacity: nextOp,
    );

    return CompositionLayer(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      x: nextX,
      y: nextY,
      width: (width ?? this.width).clamp(0.04, 1.5),
      height: (height ?? this.height).clamp(0.04, 1.5),
      scaleX: (scaleX ?? this.scaleX).clamp(0.05, 5.0),
      scaleY: (scaleY ?? this.scaleY).clamp(0.05, 5.0),
      rotationDeg: nextRot,
      opacity: nextOp,
      anchorX: (anchorX ?? this.anchorX).clamp(-0.5, 0.5),
      anchorY: (anchorY ?? this.anchorY).clamp(-0.5, 0.5),
      visible: visible ?? this.visible,
      locked: locked ?? this.locked,
      zIndex: zIndex ?? this.zIndex,
      blendMode: blendMode ?? this.blendMode,
      parentId: clearParent ? null : (parentId ?? this.parentId),
      startTimeSec: (startTimeSec ?? this.startTimeSec).clamp(0.0, 60.0),
      endTimeSec: (endTimeSec ?? this.endTimeSec).clamp(0.1, 60.0),
      playbackMode: playbackMode ?? this.playbackMode,
      spring: spring ?? this.spring,
      animation: animation ?? this.animation,
      entranceDurationSec:
          (entranceDurationSec ?? this.entranceDurationSec).clamp(0.0, 30.0),
      exitDurationSec:
          (exitDurationSec ?? this.exitDurationSec).clamp(0.0, 30.0),
      delaySec: (delaySec ?? this.delaySec).clamp(0.0, 30.0),
      tracks: tracks ?? this.tracks,
      motionPath: clearMotionPath ? null : (motionPath ?? this.motionPath),
      effects: effects ?? this.effects,
      mask: mask ?? this.mask,
      textData: syncedText,
      shapeData: shapeData ?? this.shapeData,
      imageData: imageData ?? this.imageData,
      svgData: svgData ?? this.svgData,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'scaleX': scaleX,
        'scaleY': scaleY,
        'rotationDeg': rotationDeg,
        'opacity': opacity,
        'anchorX': anchorX,
        'anchorY': anchorY,
        'visible': visible,
        'locked': locked,
        'zIndex': zIndex,
        'blendMode': blendMode.name,
        'parentId': parentId,
        'startTimeSec': startTimeSec,
        'endTimeSec': endTimeSec,
        'playbackMode': playbackMode.name,
        'spring': spring.toJson(),
        'animation': animation.toJson(),
        'entranceDurationSec': entranceDurationSec,
        'exitDurationSec': exitDurationSec,
        'delaySec': delaySec,
        'tracks': tracks.map((e) => e.toJson()).toList(),
        'motionPath': motionPath?.toJson(),
        'effects': effects.map((e) => e.toJson()).toList(),
        'mask': mask.toJson(),
        'textData': textData?.toJson(),
        'shapeData': shapeData?.toJson(),
        'imageData': imageData?.toJson(),
        'svgData': svgData?.toJson(),
      };

  factory CompositionLayer.fromJson(Map<String, dynamic> json) {
    final type = LayerType.fromName(json['type'] as String?);
    final rawTracks = json['tracks'];
    final tracks = <PropertyTrack>[];
    if (rawTracks is List) {
      for (final item in rawTracks) {
        if (item is Map) {
          tracks.add(PropertyTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawEffects = json['effects'];
    final effects = <EffectItem>[];
    if (rawEffects is List) {
      for (final item in rawEffects) {
        if (item is Map) {
          effects.add(EffectItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return CompositionLayer(
      id: (json['id'] as String?) ?? 'layer_${DateTime.now().microsecondsSinceEpoch}',
      name: (json['name'] as String?) ?? type.label,
      type: type,
      x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(-0.2, 1.2),
      y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(-0.2, 1.2),
      width: ((json['width'] as num?)?.toDouble() ?? 0.38).clamp(0.04, 1.5),
      height: ((json['height'] as num?)?.toDouble() ?? 0.24).clamp(0.04, 1.5),
      scaleX: ((json['scaleX'] as num?)?.toDouble() ?? 1.0).clamp(0.05, 5.0),
      scaleY: ((json['scaleY'] as num?)?.toDouble() ?? 1.0).clamp(0.05, 5.0),
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0)
          .clamp(-360.0, 360.0),
      opacity: ((json['opacity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0),
      anchorX: ((json['anchorX'] as num?)?.toDouble() ?? 0.0).clamp(-0.5, 0.5),
      anchorY: ((json['anchorY'] as num?)?.toDouble() ?? 0.0).clamp(-0.5, 0.5),
      visible: (json['visible'] as bool?) ?? true,
      locked: (json['locked'] as bool?) ?? false,
      zIndex: (json['zIndex'] as num?)?.toInt() ?? 0,
      blendMode: LayerBlendMode.fromName(json['blendMode'] as String?),
      parentId: json['parentId'] as String?,
      startTimeSec:
          ((json['startTimeSec'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 60.0),
      endTimeSec:
          ((json['endTimeSec'] as num?)?.toDouble() ?? 4.0).clamp(0.1, 60.0),
      playbackMode: PlaybackLoopMode.fromName(json['playbackMode'] as String?),
      spring: SpringConfig.fromJson(
        json['spring'] is Map
            ? Map<String, dynamic>.from(json['spring'] as Map)
            : null,
      ),
      animation: AnimationConfig.fromJson(
        json['animation'] is Map
            ? Map<String, dynamic>.from(json['animation'] as Map)
            : null,
      ),
      entranceDurationSec:
          ((json['entranceDurationSec'] as num?)?.toDouble() ?? 0.9)
              .clamp(0.0, 30.0),
      exitDurationSec:
          ((json['exitDurationSec'] as num?)?.toDouble() ?? 0.65)
              .clamp(0.0, 30.0),
      delaySec:
          ((json['delaySec'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 30.0),
      tracks: tracks,
      motionPath: json['motionPath'] is Map
          ? MotionPathConfig.fromJson(
              Map<String, dynamic>.from(json['motionPath'] as Map),
            )
          : null,
      effects: effects,
      mask: MaskConfig.fromJson(
        json['mask'] is Map
            ? Map<String, dynamic>.from(json['mask'] as Map)
            : null,
      ),
      textData: json['textData'] is Map
          ? TextLayer.fromJson(
              Map<String, dynamic>.from(json['textData'] as Map),
            )
          : (type == LayerType.text
              ? TextLayer(id: (json['id'] as String?) ?? 'layer_1')
              : null),
      shapeData: json['shapeData'] is Map
          ? ShapeLayerData.fromJson(
              Map<String, dynamic>.from(json['shapeData'] as Map),
            )
          : (type == LayerType.shape ? const ShapeLayerData() : null),
      imageData: json['imageData'] is Map
          ? ImageLayerData.fromJson(
              Map<String, dynamic>.from(json['imageData'] as Map),
            )
          : (type == LayerType.image ? const ImageLayerData() : null),
      svgData: json['svgData'] is Map
          ? SvgLayerData.fromJson(
              Map<String, dynamic>.from(json['svgData'] as Map),
            )
          : (type == LayerType.svg ? const SvgLayerData() : null),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CompositionLayer &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.x == x &&
        other.y == y &&
        other.width == width &&
        other.height == height &&
        other.scaleX == scaleX &&
        other.scaleY == scaleY &&
        other.rotationDeg == rotationDeg &&
        other.opacity == opacity &&
        other.anchorX == anchorX &&
        other.anchorY == anchorY &&
        other.visible == visible &&
        other.locked == locked &&
        other.zIndex == zIndex &&
        other.blendMode == blendMode &&
        other.parentId == parentId &&
        other.startTimeSec == startTimeSec &&
        other.endTimeSec == endTimeSec &&
        other.playbackMode == playbackMode &&
        other.spring == spring &&
        other.animation == animation &&
        other.entranceDurationSec == entranceDurationSec &&
        other.exitDurationSec == exitDurationSec &&
        other.delaySec == delaySec &&
        listEquals(other.tracks, tracks) &&
        other.motionPath == motionPath &&
        listEquals(other.effects, effects) &&
        other.mask == mask &&
        other.textData == textData &&
        other.shapeData == shapeData &&
        other.imageData == imageData &&
        other.svgData == svgData;
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        name,
        type,
        x,
        y,
        width,
        height,
        scaleX,
        scaleY,
        rotationDeg,
        opacity,
        anchorX,
        anchorY,
        visible,
        locked,
        zIndex,
        blendMode,
        parentId,
        startTimeSec,
        endTimeSec,
        playbackMode,
        spring,
        animation,
        entranceDurationSec,
        exitDurationSec,
        delaySec,
        Object.hashAll(tracks),
        motionPath,
        Object.hashAll(effects),
        mask,
        textData,
        shapeData,
        imageData,
        svgData,
      ]);
}
