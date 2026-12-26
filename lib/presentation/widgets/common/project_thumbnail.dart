import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/models/project.dart';

/// Lightweight deterministic thumbnail preview of a Project or Template.
/// Renders at peak hold time using the shared CompositionRenderer.
class ProjectThumbnail extends StatefulWidget {
  final Project project;
  final double? timeOverrideSec;
  final BorderRadius borderRadius;

  const ProjectThumbnail({
    super.key,
    required this.project,
    this.timeOverrideSec,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
  });

  @override
  State<ProjectThumbnail> createState() => _ProjectThumbnailState();
}

class _ProjectThumbnailState extends State<ProjectThumbnail> {
  Map<String, ui.Image> _images = {};
  String? _loadedPath;

  @override
  void initState() {
    super.initState();
    _loadBgImageIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ProjectThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.background.imagePath !=
        widget.project.background.imagePath) {
      _loadBgImageIfNeeded();
    }
  }

  Future<void> _loadBgImageIfNeeded() async {
    final path = widget.project.background.imagePath;
    if (path == _loadedPath) return;
    _loadedPath = path;
    if (path == null || path.isEmpty) {
      _disposeImages();
      if (mounted) setState(() => _images = {});
      return;
    }
    final file = File(path);
    if (!await file.exists()) return;
    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 420);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted || path != widget.project.background.imagePath) {
        frame.image.dispose();
        return;
      }
      _disposeImages();
      setState(() => _images = {path: frame.image});
    } catch (_) {}
  }

  void _disposeImages() {
    for (final img in _images.values) {
      img.dispose();
    }
    _images = {};
  }

  @override
  void dispose() {
    _disposeImages();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timing = widget.project.timing;
    final sampleTime = widget.timeOverrideSec ??
        (timing.delaySec + timing.entranceDurationSec + timing.holdDurationSec * 0.4)
            .clamp(0.0, timing.totalDurationSec);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: CustomPaint(
        painter: _ThumbnailPainter(
          project: widget.project,
          timeSec: sampleTime,
          loadedImages: _images,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ThumbnailPainter extends CustomPainter {
  final Project project;
  final double timeSec;
  final Map<String, ui.Image> loadedImages;

  _ThumbnailPainter({
    required this.project,
    required this.timeSec,
    required this.loadedImages,
  });

  @override
  void paint(Canvas canvas, Size size) {
    CompositionRenderer.paintFrame(
      canvas,
      size,
      project,
      timeSec,
      loadedImages: loadedImages,
      drawSafeGuides: false,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.timeSec != timeSec ||
        oldDelegate.loadedImages != loadedImages;
  }
}
