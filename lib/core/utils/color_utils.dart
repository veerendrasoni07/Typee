import 'package:flutter/material.dart';

class ColorUtils {
  ColorUtils._();

  static int toArgbInt(Color color) {
    return color.toARGB32();
  }

  static Color fromArgbInt(int? value, {Color fallback = Colors.white}) {
    if (value == null) return fallback;
    return Color(value);
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
