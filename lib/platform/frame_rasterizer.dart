import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/models/project.dart';

class FrameRasterizer {
  FrameRasterizer._();

  /// Decodes a local background image file into a ui.Image once before rendering frames.
  static Future<Map<String, ui.Image>> loadProjectImages(
    Project project,
  ) async {
    final images = <String, ui.Image>{};
    final path = project.background.imagePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        try {
          final bytes = await file.readAsBytes();
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          images[path] = frame.image;
          codec.dispose();
        } catch (_) {
          // Missing/corrupt image handled gracefully by renderer fallback
        }
      }
    }
    return images;
  }

  static void disposeImages(Map<String, ui.Image> images) {
    for (final img in images.values) {
      img.dispose();
    }
  }

  /// Renders a deterministic RGBA frame at [timeSec] and target [width]x[height].
  static Future<Uint8List> renderFrameRgba({
    required Project project,
    required double timeSec,
    required int width,
    required int height,
    required Map<String, ui.Image> loadedImages,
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

  /// Renders a deterministic PNG snapshot at [timeSec].
  static Future<Uint8List> renderFramePng({
    required Project project,
    required double timeSec,
    required int width,
    required int height,
    required Map<String, ui.Image> loadedImages,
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
      drawSafeGuides: false,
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
