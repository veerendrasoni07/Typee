import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/models/project.dart';

class CompositionPreview extends StatefulWidget {
  final Project project;
  final double currentTimeSec;
  final bool isPlaying;
  final bool showSafeGuides;
  final void Function(double dtSec) onTick;
  final void Function(double dxFrac, double dyFrac)? onDragDelta;
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;

  const CompositionPreview({
    super.key,
    required this.project,
    required this.currentTimeSec,
    required this.isPlaying,
    required this.showSafeGuides,
    required this.onTick,
    this.onDragDelta,
    this.onDragStart,
    this.onDragEnd,
  });

  @override
  State<CompositionPreview> createState() => _CompositionPreviewState();
}

class _CompositionPreviewState extends State<CompositionPreview>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration? _lastElapsed;
  Map<String, ui.Image> _loadedImages = {};
  String? _loadedPath;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_handleTick);
    if (widget.isPlaying) {
      _ticker.start();
    }
    _syncBackgroundImage();
  }

  @override
  void didUpdateWidget(covariant CompositionPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_ticker.isActive) {
      _lastElapsed = null;
      _ticker.start();
    } else if (!widget.isPlaying && _ticker.isActive) {
      _ticker.stop();
      _lastElapsed = null;
    }

    if (oldWidget.project.background.imagePath !=
        widget.project.background.imagePath) {
      _syncBackgroundImage();
    }
  }

  void _handleTick(Duration elapsed) {
    if (_lastElapsed == null) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = (elapsed - _lastElapsed!).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    if (dt > 0 && dt < 0.25) {
      widget.onTick(dt);
    }
  }

  Future<void> _syncBackgroundImage() async {
    final path = widget.project.background.imagePath;
    if (path == _loadedPath) return;
    _loadedPath = path;

    if (path == null || path.isEmpty) {
      _disposeImages();
      if (mounted) setState(() => _loadedImages = {});
      return;
    }

    final file = File(path);
    if (!await file.exists()) {
      _disposeImages();
      if (mounted) setState(() => _loadedImages = {});
      return;
    }

    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1080);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted || path != widget.project.background.imagePath) {
        frame.image.dispose();
        return;
      }
      _disposeImages();
      setState(() => _loadedImages = {path: frame.image});
    } catch (_) {
      _disposeImages();
      if (mounted) setState(() => _loadedImages = {});
    }
  }

  void _disposeImages() {
    for (final img in _loadedImages.values) {
      img.dispose();
    }
    _loadedImages = {};
  }

  @override
  void dispose() {
    _ticker.dispose();
    _disposeImages();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aspect = widget.project.aspectRatio;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        double canvasW = maxW;
        double canvasH = canvasW / aspect;
        if (canvasH > maxH) {
          canvasH = maxH;
          canvasW = canvasH * aspect;
        }

        return Center(
          child: GestureDetector(
            onPanStart: widget.onDragDelta != null
                ? (_) {
                    widget.onDragStart?.call();
                  }
                : null,
            onPanUpdate: widget.onDragDelta != null
                ? (details) {
                    widget.onDragDelta!(
                      details.delta.dx / canvasW,
                      details.delta.dy / canvasH,
                    );
                  }
                : null,
            onPanEnd: widget.onDragDelta != null
                ? (_) => widget.onDragEnd?.call()
                : null,
            child: Container(
              width: canvasW,
              height: canvasH,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border, width: 1),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _CompositionPainter(
                  project: widget.project,
                  timeSec: widget.currentTimeSec,
                  loadedImages: _loadedImages,
                  showSafeGuides: widget.showSafeGuides,
                ),
                isComplex: true,
                willChange: widget.isPlaying,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CompositionPainter extends CustomPainter {
  final Project project;
  final double timeSec;
  final Map<String, ui.Image> loadedImages;
  final bool showSafeGuides;

  _CompositionPainter({
    required this.project,
    required this.timeSec,
    required this.loadedImages,
    required this.showSafeGuides,
  });

  @override
  void paint(Canvas canvas, Size size) {
    CompositionRenderer.paintFrame(
      canvas,
      size,
      project,
      timeSec,
      loadedImages: loadedImages,
      drawSafeGuides: showSafeGuides,
    );
  }

  @override
  bool shouldRepaint(covariant _CompositionPainter oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.timeSec != timeSec ||
        oldDelegate.loadedImages != loadedImages ||
        oldDelegate.showSafeGuides != showSafeGuides;
  }
}
