import 'package:flutter/material.dart';

enum FontCategory {
  sansSerif('Sans Serif'),
  serif('Serif'),
  display('Display'),
  elegant('Elegant'),
  bold('Bold'),
  monospace('Monospace');

  final String label;
  const FontCategory(this.label);
}

class BundledFont {
  final String family;
  final String displayName;
  final FontCategory category;
  final List<int> supportedWeights;
  final bool supportsItalic;
  final bool isVariable;
  final String license;

  const BundledFont({
    required this.family,
    required this.displayName,
    required this.category,
    required this.supportedWeights,
    required this.supportsItalic,
    required this.isVariable,
    this.license = 'SIL Open Font License 1.1',
  });
}

class FontCatalog {
  FontCatalog._();

  static const String defaultFontFamily = 'Inter';

  static const List<BundledFont> all = [
    BundledFont(
      family: 'Inter',
      displayName: 'Inter',
      category: FontCategory.sansSerif,
      supportedWeights: [300, 400, 500, 600, 700, 800, 900],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'DMSans',
      displayName: 'DM Sans',
      category: FontCategory.sansSerif,
      supportedWeights: [300, 400, 500, 600, 700, 800],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'PlayfairDisplay',
      displayName: 'Playfair Display',
      category: FontCategory.serif,
      supportedWeights: [400, 500, 600, 700, 800, 900],
      supportsItalic: true,
      isVariable: true,
    ),
    BundledFont(
      family: 'Lora',
      displayName: 'Lora',
      category: FontCategory.serif,
      supportedWeights: [400, 500, 600, 700],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'BebasNeue',
      displayName: 'Bebas Neue',
      category: FontCategory.display,
      supportedWeights: [400],
      supportsItalic: false,
      isVariable: false,
    ),
    BundledFont(
      family: 'Syne',
      displayName: 'Syne',
      category: FontCategory.display,
      supportedWeights: [400, 500, 600, 700, 800],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'CormorantGaramond',
      displayName: 'Cormorant Garamond',
      category: FontCategory.elegant,
      supportedWeights: [300, 400, 500, 600, 700],
      supportsItalic: true,
      isVariable: true,
    ),
    BundledFont(
      family: 'Cinzel',
      displayName: 'Cinzel',
      category: FontCategory.elegant,
      supportedWeights: [400, 500, 600, 700, 800, 900],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'Anton',
      displayName: 'Anton',
      category: FontCategory.bold,
      supportedWeights: [400],
      supportsItalic: false,
      isVariable: false,
    ),
    BundledFont(
      family: 'Montserrat',
      displayName: 'Montserrat',
      category: FontCategory.bold,
      supportedWeights: [300, 400, 500, 600, 700, 800, 900],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'Oswald',
      displayName: 'Oswald',
      category: FontCategory.bold,
      supportedWeights: [300, 400, 500, 600, 700],
      supportsItalic: false,
      isVariable: true,
    ),
    BundledFont(
      family: 'JetBrainsMono',
      displayName: 'JetBrains Mono',
      category: FontCategory.monospace,
      supportedWeights: [300, 400, 500, 600, 700, 800],
      supportsItalic: false,
      isVariable: true,
    ),
  ];

  static BundledFont resolve(String family) {
    for (final font in all) {
      if (font.family == family) return font;
    }
    return all.first;
  }

  static List<BundledFont> byCategory(FontCategory category) {
    return all.where((f) => f.category == category).toList();
  }

  /// Builds a Flutter TextStyle with explicit variable-font weight variation
  /// so preview and export PictureRecorder render exact font weights.
  static TextStyle buildTextStyle({
    required String family,
    required double fontSize,
    required int weightValue,
    required Color color,
    double letterSpacing = 0.0,
    double height = 1.2,
    bool italic = false,
    List<Shadow>? shadows,
    Paint? foreground,
  }) {
    final resolved = resolve(family);
    final clampedWeight = _closestSupportedWeight(resolved, weightValue);
    final flutterWeight = _weightFromInt(clampedWeight);

    return TextStyle(
      fontFamily: resolved.family,
      fontSize: fontSize,
      fontWeight: flutterWeight,
      fontStyle: (italic && resolved.supportsItalic)
          ? FontStyle.italic
          : FontStyle.normal,
      letterSpacing: letterSpacing,
      height: height,
      color: foreground == null ? color : null,
      foreground: foreground,
      shadows: shadows,
      fontVariations: resolved.isVariable
          ? [FontVariation('wght', clampedWeight.toDouble())]
          : null,
    );
  }

  static int _closestSupportedWeight(BundledFont font, int target) {
    if (font.supportedWeights.contains(target)) return target;
    int best = font.supportedWeights.first;
    int minDiff = (best - target).abs();
    for (final w in font.supportedWeights) {
      final diff = (w - target).abs();
      if (diff < minDiff) {
        minDiff = diff;
        best = w;
      }
    }
    return best;
  }

  static FontWeight _weightFromInt(int value) {
    switch (value) {
      case 100:
        return FontWeight.w100;
      case 200:
        return FontWeight.w200;
      case 300:
        return FontWeight.w300;
      case 400:
        return FontWeight.w400;
      case 500:
        return FontWeight.w500;
      case 600:
        return FontWeight.w600;
      case 700:
        return FontWeight.w700;
      case 800:
        return FontWeight.w800;
      case 900:
        return FontWeight.w900;
      default:
        return FontWeight.w400;
    }
  }
}
