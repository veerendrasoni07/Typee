import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:typemotion/domain/models/composition_layer.dart';

enum TextAlignOption {
  left('Left', TextAlign.left),
  center('Center', TextAlign.center),
  right('Right', TextAlign.right);

  final String label;
  final TextAlign flutterAlign;
  const TextAlignOption(this.label, this.flutterAlign);

  static TextAlignOption fromName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return TextAlignOption.center;
  }
}

class TextLayer {
  final String id;
  final String text;
  final String fontFamily;
  final double fontSize; // Reference scale relative to 1080px width
  final int fontWeight; // 300 .. 900
  final bool italic;
  final double letterSpacing;
  final double wordSpacing;
  final double lineHeight;
  final TextAlignOption textAlign;
  final int colorValue;
  final double opacity; // 0.0 .. 1.0
  final double x; // Normalized 0..1 (0.5 = horizontal center)
  final double y; // Normalized 0..1 (0.5 = vertical center)
  final double rotationDeg;
  final bool shadowEnabled;
  final int shadowColorValue;
  final double shadowBlur;
  final double shadowOffsetX;
  final double shadowOffsetY;
  final bool strokeEnabled;
  final int strokeColorValue;
  final double strokeWidth;
  final double maxWidthFraction;

  // Advanced studio typography properties
  final bool gradientEnabled;
  final List<int> gradientColors;
  final double gradientAngleDeg;
  final bool gradientAnimated;
  final bool bgEnabled;
  final int bgColorValue;
  final double bgPadding;
  final double bgCornerRadius;
  final bool extrusionEnabled;
  final double extrusionDepth;
  final double extrusionAngleDeg;
  final int extrusionColorValue;
  final TextPathMode pathMode;
  final double pathCurvature; // -1.0 .. 1.0
  final StaggerScope staggerScope;
  final StaggerSequence staggerSequence;

  const TextLayer({
    required this.id,
    this.text = 'Motion\nMeets Type.',
    this.fontFamily = 'Syne',
    this.fontSize = 86.0,
    this.fontWeight = 700,
    this.italic = false,
    this.letterSpacing = -1.5,
    this.wordSpacing = 0.0,
    this.lineHeight = 1.12,
    this.textAlign = TextAlignOption.center,
    this.colorValue = 0xFFF6F5F8,
    this.opacity = 1.0,
    this.x = 0.5,
    this.y = 0.5,
    this.rotationDeg = 0.0,
    this.shadowEnabled = false,
    this.shadowColorValue = 0x99000000,
    this.shadowBlur = 16.0,
    this.shadowOffsetX = 0.0,
    this.shadowOffsetY = 8.0,
    this.strokeEnabled = false,
    this.strokeColorValue = 0xFF8B5CF6,
    this.strokeWidth = 3.0,
    this.maxWidthFraction = 0.86,
    this.gradientEnabled = false,
    this.gradientColors = const [0xFFA78BFA, 0xFF38BDF8],
    this.gradientAngleDeg = 0.0,
    this.gradientAnimated = false,
    this.bgEnabled = false,
    this.bgColorValue = 0xCC181826,
    this.bgPadding = 24.0,
    this.bgCornerRadius = 18.0,
    this.extrusionEnabled = false,
    this.extrusionDepth = 8.0,
    this.extrusionAngleDeg = 135.0,
    this.extrusionColorValue = 0xFF4C1D95,
    this.pathMode = TextPathMode.none,
    this.pathCurvature = 0.35,
    this.staggerScope = StaggerScope.character,
    this.staggerSequence = StaggerSequence.forward,
  });

  TextLayer copyWith({
    String? id,
    String? text,
    String? fontFamily,
    double? fontSize,
    int? fontWeight,
    bool? italic,
    double? letterSpacing,
    double? wordSpacing,
    double? lineHeight,
    TextAlignOption? textAlign,
    int? colorValue,
    double? opacity,
    double? x,
    double? y,
    double? rotationDeg,
    bool? shadowEnabled,
    int? shadowColorValue,
    double? shadowBlur,
    double? shadowOffsetX,
    double? shadowOffsetY,
    bool? strokeEnabled,
    int? strokeColorValue,
    double? strokeWidth,
    double? maxWidthFraction,
    bool? gradientEnabled,
    List<int>? gradientColors,
    double? gradientAngleDeg,
    bool? gradientAnimated,
    bool? bgEnabled,
    int? bgColorValue,
    double? bgPadding,
    double? bgCornerRadius,
    bool? extrusionEnabled,
    double? extrusionDepth,
    double? extrusionAngleDeg,
    int? extrusionColorValue,
    TextPathMode? pathMode,
    double? pathCurvature,
    StaggerScope? staggerScope,
    StaggerSequence? staggerSequence,
  }) {
    final safeGrad = gradientColors ?? this.gradientColors;
    return TextLayer(
      id: id ?? this.id,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: (fontSize ?? this.fontSize).clamp(18.0, 260.0),
      fontWeight: (fontWeight ?? this.fontWeight).clamp(100, 900),
      italic: italic ?? this.italic,
      letterSpacing: (letterSpacing ?? this.letterSpacing).clamp(-10.0, 40.0),
      wordSpacing: (wordSpacing ?? this.wordSpacing).clamp(-10.0, 60.0),
      lineHeight: (lineHeight ?? this.lineHeight).clamp(0.8, 2.5),
      textAlign: textAlign ?? this.textAlign,
      colorValue: colorValue ?? this.colorValue,
      opacity: (opacity ?? this.opacity).clamp(0.0, 1.0),
      x: (x ?? this.x).clamp(0.05, 0.95),
      y: (y ?? this.y).clamp(0.05, 0.95),
      rotationDeg: (rotationDeg ?? this.rotationDeg).clamp(-180.0, 180.0),
      shadowEnabled: shadowEnabled ?? this.shadowEnabled,
      shadowColorValue: shadowColorValue ?? this.shadowColorValue,
      shadowBlur: (shadowBlur ?? this.shadowBlur).clamp(0.0, 60.0),
      shadowOffsetX: (shadowOffsetX ?? this.shadowOffsetX).clamp(-60.0, 60.0),
      shadowOffsetY: (shadowOffsetY ?? this.shadowOffsetY).clamp(-60.0, 60.0),
      strokeEnabled: strokeEnabled ?? this.strokeEnabled,
      strokeColorValue: strokeColorValue ?? this.strokeColorValue,
      strokeWidth: (strokeWidth ?? this.strokeWidth).clamp(0.5, 24.0),
      maxWidthFraction:
          (maxWidthFraction ?? this.maxWidthFraction).clamp(0.3, 0.96),
      gradientEnabled: gradientEnabled ?? this.gradientEnabled,
      gradientColors: safeGrad.length >= 2
          ? safeGrad
          : const [0xFFA78BFA, 0xFF38BDF8],
      gradientAngleDeg: (gradientAngleDeg ?? this.gradientAngleDeg) % 360.0,
      gradientAnimated: gradientAnimated ?? this.gradientAnimated,
      bgEnabled: bgEnabled ?? this.bgEnabled,
      bgColorValue: bgColorValue ?? this.bgColorValue,
      bgPadding: (bgPadding ?? this.bgPadding).clamp(4.0, 80.0),
      bgCornerRadius: (bgCornerRadius ?? this.bgCornerRadius).clamp(0.0, 80.0),
      extrusionEnabled: extrusionEnabled ?? this.extrusionEnabled,
      extrusionDepth: (extrusionDepth ?? this.extrusionDepth).clamp(1.0, 32.0),
      extrusionAngleDeg: (extrusionAngleDeg ?? this.extrusionAngleDeg) % 360.0,
      extrusionColorValue: extrusionColorValue ?? this.extrusionColorValue,
      pathMode: pathMode ?? this.pathMode,
      pathCurvature: (pathCurvature ?? this.pathCurvature).clamp(-1.0, 1.0),
      staggerScope: staggerScope ?? this.staggerScope,
      staggerSequence: staggerSequence ?? this.staggerSequence,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'fontWeight': fontWeight,
        'italic': italic,
        'letterSpacing': letterSpacing,
        'wordSpacing': wordSpacing,
        'lineHeight': lineHeight,
        'textAlign': textAlign.name,
        'colorValue': colorValue,
        'opacity': opacity,
        'x': x,
        'y': y,
        'rotationDeg': rotationDeg,
        'shadowEnabled': shadowEnabled,
        'shadowColorValue': shadowColorValue,
        'shadowBlur': shadowBlur,
        'shadowOffsetX': shadowOffsetX,
        'shadowOffsetY': shadowOffsetY,
        'strokeEnabled': strokeEnabled,
        'strokeColorValue': strokeColorValue,
        'strokeWidth': strokeWidth,
        'maxWidthFraction': maxWidthFraction,
        'gradientEnabled': gradientEnabled,
        'gradientColors': gradientColors,
        'gradientAngleDeg': gradientAngleDeg,
        'gradientAnimated': gradientAnimated,
        'bgEnabled': bgEnabled,
        'bgColorValue': bgColorValue,
        'bgPadding': bgPadding,
        'bgCornerRadius': bgCornerRadius,
        'extrusionEnabled': extrusionEnabled,
        'extrusionDepth': extrusionDepth,
        'extrusionAngleDeg': extrusionAngleDeg,
        'extrusionColorValue': extrusionColorValue,
        'pathMode': pathMode.name,
        'pathCurvature': pathCurvature,
        'staggerScope': staggerScope.name,
        'staggerSequence': staggerSequence.name,
      };

  factory TextLayer.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TextLayer(id: 'layer_1');
    final rawGrad = json['gradientColors'];
    final gradColors = rawGrad is List
        ? rawGrad.whereType<num>().map((e) => e.toInt()).toList()
        : <int>[0xFFA78BFA, 0xFF38BDF8];

    return TextLayer(
      id: (json['id'] as String?) ?? 'layer_1',
      text: (json['text'] as String?) ?? 'Motion\nMeets Type.',
      fontFamily: (json['fontFamily'] as String?) ?? 'Syne',
      fontSize:
          ((json['fontSize'] as num?)?.toDouble() ?? 86.0).clamp(18.0, 260.0),
      fontWeight: ((json['fontWeight'] as num?)?.toInt() ?? 700).clamp(100, 900),
      italic: (json['italic'] as bool?) ?? false,
      letterSpacing: ((json['letterSpacing'] as num?)?.toDouble() ?? -1.5)
          .clamp(-10.0, 40.0),
      wordSpacing:
          ((json['wordSpacing'] as num?)?.toDouble() ?? 0.0).clamp(-10.0, 60.0),
      lineHeight:
          ((json['lineHeight'] as num?)?.toDouble() ?? 1.12).clamp(0.8, 2.5),
      textAlign: TextAlignOption.fromName(json['textAlign'] as String?),
      colorValue: (json['colorValue'] as int?) ?? 0xFFF6F5F8,
      opacity: ((json['opacity'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0),
      x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
      y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0)
          .clamp(-180.0, 180.0),
      shadowEnabled: (json['shadowEnabled'] as bool?) ?? false,
      shadowColorValue: (json['shadowColorValue'] as int?) ?? 0x99000000,
      shadowBlur:
          ((json['shadowBlur'] as num?)?.toDouble() ?? 16.0).clamp(0.0, 60.0),
      shadowOffsetX: ((json['shadowOffsetX'] as num?)?.toDouble() ?? 0.0)
          .clamp(-60.0, 60.0),
      shadowOffsetY: ((json['shadowOffsetY'] as num?)?.toDouble() ?? 8.0)
          .clamp(-60.0, 60.0),
      strokeEnabled: (json['strokeEnabled'] as bool?) ?? false,
      strokeColorValue: (json['strokeColorValue'] as int?) ?? 0xFF8B5CF6,
      strokeWidth:
          ((json['strokeWidth'] as num?)?.toDouble() ?? 3.0).clamp(0.5, 24.0),
      maxWidthFraction: ((json['maxWidthFraction'] as num?)?.toDouble() ?? 0.86)
          .clamp(0.3, 0.96),
      gradientEnabled: (json['gradientEnabled'] as bool?) ?? false,
      gradientColors: gradColors.length >= 2
          ? gradColors
          : const [0xFFA78BFA, 0xFF38BDF8],
      gradientAngleDeg:
          ((json['gradientAngleDeg'] as num?)?.toDouble() ?? 0.0) % 360.0,
      gradientAnimated: (json['gradientAnimated'] as bool?) ?? false,
      bgEnabled: (json['bgEnabled'] as bool?) ?? false,
      bgColorValue: (json['bgColorValue'] as int?) ?? 0xCC181826,
      bgPadding:
          ((json['bgPadding'] as num?)?.toDouble() ?? 24.0).clamp(4.0, 80.0),
      bgCornerRadius: ((json['bgCornerRadius'] as num?)?.toDouble() ?? 18.0)
          .clamp(0.0, 80.0),
      extrusionEnabled: (json['extrusionEnabled'] as bool?) ?? false,
      extrusionDepth: ((json['extrusionDepth'] as num?)?.toDouble() ?? 8.0)
          .clamp(1.0, 32.0),
      extrusionAngleDeg:
          ((json['extrusionAngleDeg'] as num?)?.toDouble() ?? 135.0) % 360.0,
      extrusionColorValue: (json['extrusionColorValue'] as int?) ?? 0xFF4C1D95,
      pathMode: TextPathMode.fromName(json['pathMode'] as String?),
      pathCurvature:
          ((json['pathCurvature'] as num?)?.toDouble() ?? 0.35).clamp(-1.0, 1.0),
      staggerScope: StaggerScope.fromName(json['staggerScope'] as String?),
      staggerSequence:
          StaggerSequence.fromName(json['staggerSequence'] as String?),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TextLayer &&
        other.id == id &&
        other.text == text &&
        other.fontFamily == fontFamily &&
        other.fontSize == fontSize &&
        other.fontWeight == fontWeight &&
        other.italic == italic &&
        other.letterSpacing == letterSpacing &&
        other.wordSpacing == wordSpacing &&
        other.lineHeight == lineHeight &&
        other.textAlign == textAlign &&
        other.colorValue == colorValue &&
        other.opacity == opacity &&
        other.x == x &&
        other.y == y &&
        other.rotationDeg == rotationDeg &&
        other.shadowEnabled == shadowEnabled &&
        other.shadowColorValue == shadowColorValue &&
        other.shadowBlur == shadowBlur &&
        other.shadowOffsetX == shadowOffsetX &&
        other.shadowOffsetY == shadowOffsetY &&
        other.strokeEnabled == strokeEnabled &&
        other.strokeColorValue == strokeColorValue &&
        other.strokeWidth == strokeWidth &&
        other.maxWidthFraction == maxWidthFraction &&
        other.gradientEnabled == gradientEnabled &&
        listEquals(other.gradientColors, gradientColors) &&
        other.gradientAngleDeg == gradientAngleDeg &&
        other.gradientAnimated == gradientAnimated &&
        other.bgEnabled == bgEnabled &&
        other.bgColorValue == bgColorValue &&
        other.bgPadding == bgPadding &&
        other.bgCornerRadius == bgCornerRadius &&
        other.extrusionEnabled == extrusionEnabled &&
        other.extrusionDepth == extrusionDepth &&
        other.extrusionAngleDeg == extrusionAngleDeg &&
        other.extrusionColorValue == extrusionColorValue &&
        other.pathMode == pathMode &&
        other.pathCurvature == pathCurvature &&
        other.staggerScope == staggerScope &&
        other.staggerSequence == staggerSequence;
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        text,
        fontFamily,
        fontSize,
        fontWeight,
        italic,
        letterSpacing,
        wordSpacing,
        lineHeight,
        textAlign,
        colorValue,
        opacity,
        x,
        y,
        rotationDeg,
        shadowEnabled,
        shadowColorValue,
        shadowBlur,
        shadowOffsetX,
        shadowOffsetY,
        strokeEnabled,
        strokeColorValue,
        strokeWidth,
        maxWidthFraction,
        gradientEnabled,
        Object.hashAll(gradientColors),
        gradientAngleDeg,
        gradientAnimated,
        bgEnabled,
        bgColorValue,
        bgPadding,
        bgCornerRadius,
        extrusionEnabled,
        extrusionDepth,
        extrusionAngleDeg,
        extrusionColorValue,
        pathMode,
        pathCurvature,
        staggerScope,
        staggerSequence,
      ]);
}
