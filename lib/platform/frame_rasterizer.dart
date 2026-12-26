import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/project.dart';

class FrameRasterizer {
  FrameRasterizer._();

  /// Decodes all local images referenced by background, image layers, and masks.
  static Future<Map<String, ui.Image>> loadProjectImages(
    Project project,
  ) async {
    final paths = <String>{};
    if (project.background.imagePath != null &&
        project.background.imagePath!.isNotEmpty) {
      paths.add(project.background.imagePath!);
    }
    for (final node in project.nodes) {
      if (node.imageData?.imagePath != null &&
          node.imageData!.imagePath!.isNotEmpty) {
        paths.add(node.imageData!.imagePath!);
      }
      if (node.mask.maskImagePath != null &&
          node.mask.maskImagePath!.isNotEmpty) {
        paths.add(node.mask.maskImagePath!);
      }
    }

    final images = <String, ui.Image>{};
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) {
        try {
          final bytes = await file.readAsBytes();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          images[path] = frame.image;
          codec.dispose();
        } catch (_) {}
      }
    }
    return images;
  }

  /// Compiles all SVGs (local files or built-in vector presets) used in [project].
  static Future<Map<String, CachedSvgPicture>> loadProjectSvgs(
    Project project,
  ) async {
    final svgs = <String, CachedSvgPicture>{};
    for (final node in project.nodes) {
      final svgData = node.svgData;
      if (svgData == null) continue;

      if (svgData.assetPath != null && svgData.assetPath!.isNotEmpty) {
        final key = svgData.assetPath!;
        if (!svgs.containsKey(key)) {
          String? raw = svgData.svgContent;
          if (raw == null || raw.isEmpty) {
            final file = File(key);
            if (await file.exists()) {
              raw = await file.readAsString();
            }
          }
          if (raw != null) {
            final compiled = await SvgPictureLoader.compileSvg(raw);
            if (compiled != null) svgs[key] = compiled;
          }
        }
      } else if (svgData.builtinId != null) {
        final key = 'builtin:${svgData.builtinId}';
        if (!svgs.containsKey(key)) {
          final raw = SvgValidator.findBuiltinSvg(svgData.builtinId);
          if (raw != null) {
            final compiled = await SvgPictureLoader.compileSvg(raw);
            if (compiled != null) svgs[key] = compiled;
          }
        }
      }
    }
    return svgs;
  }

  static void disposeImages(Map<String, ui.Image> images) {
    for (final img in images.values) {
      img.dispose();
    }
  }

  static void disposeSvgs(Map<String, CachedSvgPicture> svgs) {
    for (final s in svgs.values) {
      s.picture.dispose();
    }
  }

  /// Renders a deterministic RGBA frame at [timeSec] and target [width]x[height].
  static Future<Uint8List> renderFrameRgba({
    required Project project,
    required double timeSec,
    required int width,
    required int height,
    required Map<String, ui.Image> loadedImages,
    Map<String, CachedSvgPicture> loadedSvgs = const {},
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    );
    CompositionRenderer.paintFrame(
      canvas,
      Size(width.toDouble(), height.toDouble()),
      project,
      timeSec,
      loadedImages: loadedImages,
      loadedSvgs: loadedSvgs,
      drawSafeGuides: false,
    );
    final picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(width, height);
    picture.dispose();
    try {
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) {
        throw StateError('Failed to extract RGBA frame buffer');
      }
      return byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
    } finally {
      image.dispose();
    }
  }

  /// Renders a deterministic PNG snapshot at [timeSec] (supports transparent background).
  static Future<Uint8List> renderFramePng({
    required Project project,
    required double timeSec,
    required int width,
    required int height,
    required Map<String, ui.Image> loadedImages,
    Map<String, CachedSvgPicture> loadedSvgs = const {},
    bool transparentBackground = false,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    );
    CompositionRenderer.paintFrame(
      canvas,
      Size(width.toDouble(), height.toDouble()),
      project,
      timeSec,
      loadedImages: loadedImages,
      loadedSvgs: loadedSvgs,
      drawSafeGuides: false,
      transparentBackground: transparentBackground,
    );
    final picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(width, height);
    picture.dispose();
    try {
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode PNG frame');
      }
      return byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
    } finally {
      image.dispose();
    }
  }
}
