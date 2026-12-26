import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:xml/xml.dart';

class SvgValidationResult {
  final bool valid;
  final String? sanitizedSvg;
  final String? error;

  const SvgValidationResult({
    required this.valid,
    this.sanitizedSvg,
    this.error,
  });
}

class BuiltinVectorPreset {
  final String id;
  final String name;
  final String svg;

  const BuiltinVectorPreset({
    required this.id,
    required this.name,
    required this.svg,
  });
}

class SvgValidator {
  SvgValidator._();

  static const int maxSvgBytes = 1500 * 1024;

  static const List<BuiltinVectorPreset> builtins = [
    BuiltinVectorPreset(
      id: 'spark_badge',
      name: 'Spark Star',
      svg:
          '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><path d="M60 6L72 48L114 60L72 72L60 114L48 72L6 60L48 48Z" fill="#8B5CF6"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'play_ring',
      name: 'Play Ring',
      svg:
          '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><circle cx="60" cy="60" r="52" fill="none" stroke="#38BDF8" stroke-width="6"/><polygon points="48,38 86,60 48,82" fill="#FFFFFF"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'geometric_burst',
      name: 'Prism Burst',
      svg:
          '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><polygon points="60,8 106,34 106,86 60,112 14,86 14,34" fill="none" stroke="#A78BFA" stroke-width="5"/><polygon points="60,24 92,42 92,78 60,96 28,78 28,42" fill="#8B5CF6" fill-opacity="0.35"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'frame_corners',
      name: 'Viewfinder',
      svg:
          '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><path d="M12 36V12H36M84 12H108V36M108 84V108H84M36 108H12V84" fill="none" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'wave_ribbon',
      name: 'Wave Ribbon',
      svg:
          '<svg viewBox="0 0 160 80" xmlns="http://www.w3.org/2000/svg"><path d="M8 40C32 10 56 10 80 40C104 70 128 70 152 40" fill="none" stroke="#38BDF8" stroke-width="8" stroke-linecap="round"/><path d="M8 56C32 26 56 26 80 56C104 86 128 86 152 56" fill="none" stroke="#8B5CF6" stroke-width="5" stroke-linecap="round" stroke-opacity="0.7"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'pulse_wave',
      name: 'Equalizer',
      svg:
          '<svg viewBox="0 0 140 100" xmlns="http://www.w3.org/2000/svg"><rect x="14" y="34" width="12" height="32" rx="6" fill="#A78BFA"/><rect x="38" y="18" width="12" height="64" rx="6" fill="#8B5CF6"/><rect x="62" y="8" width="12" height="84" rx="6" fill="#38BDF8"/><rect x="86" y="24" width="12" height="52" rx="6" fill="#8B5CF6"/><rect x="110" y="38" width="12" height="24" rx="6" fill="#A78BFA"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'arrow_badge',
      name: 'Motion Arrow',
      svg:
          '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><circle cx="60" cy="60" r="52" fill="#8B5CF6"/><path d="M40 60H78M64 44L80 60L64 76" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/></svg>',
    ),
    BuiltinVectorPreset(
      id: 'star_emblem',
      name: 'Laurel Crest',
      svg:
          '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><circle cx="60" cy="60" r="46" fill="none" stroke="#FBBF24" stroke-width="4" stroke-dasharray="10 6"/><polygon points="60,24 69,48 95,48 74,63 82,88 60,73 38,88 46,63 25,48 51,48" fill="#FBBF24"/></svg>',
    ),
  ];

  static String? findBuiltinSvg(String? id) {
    if (id == null) return null;
    for (final b in builtins) {
      if (b.id == id) return b.svg;
    }
    return null;
  }

  /// Validates and sanitizes an imported SVG string offline.
  /// Rejects scripts, event handlers, foreignObjects, and external network URIs.
  static SvgValidationResult validateAndSanitize(String rawSvg) {
    final trimmed = rawSvg.trim();
    if (trimmed.isEmpty) {
      return const SvgValidationResult(
        valid: false,
        error: 'SVG file is empty.',
      );
    }
    if (trimmed.length > maxSvgBytes) {
      return const SvgValidationResult(
        valid: false,
        error: 'SVG file exceeds 1.5 MB size limit.',
      );
    }

    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(trimmed);
    } catch (e) {
      return SvgValidationResult(
        valid: false,
        error: 'Invalid SVG XML syntax: $e',
      );
    }

    final root = doc.rootElement;
    if (root.name.local.toLowerCase() != 'svg') {
      return const SvgValidationResult(
        valid: false,
        error: 'File root element must be <svg>.',
      );
    }

    // Reject dangerous tags & external URIs
    final forbiddenTags = {'script', 'foreignobject', 'iframe', 'object', 'embed'};
    for (final el in doc.descendants.whereType<XmlElement>()) {
      final tag = el.name.local.toLowerCase();
      if (forbiddenTags.contains(tag)) {
        return SvgValidationResult(
          valid: false,
          error: 'Unsupported or unsafe SVG element <$tag> rejected.',
        );
      }
      for (final attr in el.attributes) {
        final name = attr.name.local.toLowerCase();
        final val = attr.value.trim().toLowerCase();
        if (name.startsWith('on')) {
          return SvgValidationResult(
            valid: false,
            error: 'Event handler attribute "$name" is not allowed in SVG.',
          );
        }
        if (val.contains('javascript:') ||
            val.startsWith('http://') ||
            val.startsWith('https://')) {
          return const SvgValidationResult(
            valid: false,
            error: 'External URLs or script URIs are not allowed in offline SVG.',
          );
        }
      }
    }

    return SvgValidationResult(
      valid: true,
      sanitizedSvg: doc.toXmlString(),
    );
  }
}

class CachedSvgPicture {
  final ui.Picture picture;
  final Size size;

  const CachedSvgPicture({required this.picture, required this.size});
}

class SvgPictureLoader {
  SvgPictureLoader._();

  static Future<CachedSvgPicture?> compileSvg(String rawSvg) async {
    final check = SvgValidator.validateAndSanitize(rawSvg);
    if (!check.valid || check.sanitizedSvg == null) return null;
    try {
      final info = await vg.loadPicture(
        SvgStringLoader(check.sanitizedSvg!),
        null,
      );
      return CachedSvgPicture(picture: info.picture, size: info.size);
    } catch (_) {
      return null;
    }
  }
}
