import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';

/// Typography tokens for TypeMotion UI.
/// Uses locally bundled Inter, Syne, and JetBrainsMono fonts.
class AppTypography {
  AppTypography._();

  static const String uiFont = 'Inter';
  static const String displayFont = 'Syne';
  static const String monoFont = 'JetBrainsMono';

  static TextStyle get brandTitle => const TextStyle(
        fontFamily: displayFont,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: AppColors.textPrimary,
        fontVariations: [FontVariation('wght', 800)],
      );

  static TextStyle get headingLarge => const TextStyle(
        fontFamily: uiFont,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: AppColors.textPrimary,
        fontVariations: [FontVariation('wght', 700)],
      );

  static TextStyle get headingMedium => const TextStyle(
        fontFamily: uiFont,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: AppColors.textPrimary,
        fontVariations: [FontVariation('wght', 600)],
      );

  static TextStyle get headingSmall => const TextStyle(
        fontFamily: uiFont,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: AppColors.textPrimary,
        fontVariations: [FontVariation('wght', 600)],
      );

  static TextStyle get bodyMedium => const TextStyle(
        fontFamily: uiFont,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.textPrimary,
        fontVariations: [FontVariation('wght', 400)],
      );

  static TextStyle get bodySmall => const TextStyle(
        fontFamily: uiFont,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: AppColors.textSecondary,
        fontVariations: [FontVariation('wght', 400)],
      );

  static TextStyle get labelSmall => const TextStyle(
        fontFamily: uiFont,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: AppColors.textSecondary,
        fontVariations: [FontVariation('wght', 600)],
      );

  static TextStyle get numericMono => const TextStyle(
        fontFamily: monoFont,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        fontFeatures: [FontFeature.tabularFigures()],
        fontVariations: [FontVariation('wght', 500)],
      );
}
