import 'package:flutter/material.dart';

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

  const TextLayer({
    required this.id,
    this.text = 'Motion\nMeets Type.',
    this.fontFamily = 'Syne',
    this.fontSize = 86.0,
    this.fontWeight = 700,
    this.italic = false,
    this.letterSpacing = -1.5,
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
  });

  TextLayer copyWith({
    String? id,
    String? text,
    String? fontFamily,
    double? fontSize,
    int? fontWeight,
    bool? italic,
    double? letterSpacing,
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
  }) {
    return TextLayer(
      id: id ?? this.id,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: (fontSize ?? this.fontSize).clamp(18.0, 260.0),
      fontWeight: (fontWeight ?? this.fontWeight).clamp(100, 900),
      italic: italic ?? this.italic,
      letterSpacing: (letterSpacing ?? this.letterSpacing).clamp(-10.0, 40.0),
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
      };

  factory TextLayer.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TextLayer(id: 'layer_1');
    return TextLayer(
      id: (json['id'] as String?) ?? 'layer_1',
      text: (json['text'] as String?) ?? 'Motion\nMeets Type.',
      fontFamily: (json['fontFamily'] as String?) ?? 'Syne',
      fontSize: ((json['fontSize'] as num?)?.toDouble() ?? 86.0)
          .clamp(18.0, 260.0),
      fontWeight: ((json['fontWeight'] as num?)?.toInt() ?? 700).clamp(100, 900),
      italic: (json['italic'] as bool?) ?? false,
      letterSpacing: ((json['letterSpacing'] as num?)?.toDouble() ?? -1.5)
          .clamp(-10.0, 40.0),
      lineHeight: ((json['lineHeight'] as num?)?.toDouble() ?? 1.12)
          .clamp(0.8, 2.5),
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
        other.maxWidthFraction == maxWidthFraction;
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
      ]);
}
