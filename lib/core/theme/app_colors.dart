import 'package:flutter/material.dart';

/// Studio color palette for TypeMotion.
/// Near-black charcoal surfaces with electric violet & subtle blue accents.
class AppColors {
  AppColors._();

  // Primary surfaces
  static const Color background = Color(0xFF0A0A0D);
  static const Color surface = Color(0xFF131319);
  static const Color surfaceElevated = Color(0xFF1C1C26);
  static const Color surfaceHighlight = Color(0xFF262634);
  static const Color editorCanvasBackdrop = Color(0xFF070709);

  // Accents
  static const Color primary = Color(0xFF8B5CF6); // Electric violet
  static const Color primaryBright = Color(0xFFA78BFA);
  static const Color primaryDim = Color(0xFF6D28D9);
  static const Color secondary = Color(0xFF38BDF8); // Subtle sky blue
  static const Color secondaryDim = Color(0xFF0284C7);

  // Text
  static const Color textPrimary = Color(0xFFF6F5F8); // Warm white
  static const Color textSecondary = Color(0xFF9A9AA8); // Muted grey
  static const Color textTertiary = Color(0xFF626270);

  // Borders & Dividers
  static const Color border = Color(0xFF262632);
  static const Color borderSubtle = Color(0xFF1B1B24);

  // Semantic
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFF87171);
  static const Color info = Color(0xFF60A5FA);

  // Quick swatch palette for typography & backgrounds
  static const List<Color> studioSwatches = [
    Color(0xFFFFFFFF),
    Color(0xFFF5F2EB),
    Color(0xFF0A0A0D),
    Color(0xFF181820),
    Color(0xFF8B5CF6),
    Color(0xFF38BDF8),
    Color(0xFFF43F5E),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFFEC4899),
    Color(0xFFEAB308),
    Color(0xFF6366F1),
  ];
}
