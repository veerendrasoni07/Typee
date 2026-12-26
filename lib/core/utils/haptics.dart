import 'package:flutter/services.dart';

class Haptics {
  Haptics._();

  static bool enabled = true;

  static void light() {
    if (enabled) {
      HapticFeedback.lightImpact();
    }
  }

  static void selection() {
    if (enabled) {
      HapticFeedback.selectionClick();
    }
  }

  static void medium() {
    if (enabled) {
      HapticFeedback.mediumImpact();
    }
  }
}
