import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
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
  Map<String, CachedSvgPicture> _svgs = {};
  String _signature = '';

  @override
  void initState() {
    super.initState();
    _loadAssetsIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ProjectThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_computeSig(widget.project) != _signature) {
      _loadAssetsIfNeeded();
    }
  }

  String _computeSig(Project p) {
    final parts = <String>[p.background.imagePath ?? ''];
    for (final n in p.nodes) {
      if (n.imageData?.imagePath != null) parts.add(n.imageData!.imagePath!);
      if (n.svgData != null) {
        parts.add(n.svgData!.assetPath ?? n.svgData!.builtinId ?? '');
      }
    }
    return parts.join('|');
  }

  Future<void> _loadAssetsIfNeeded() async {
    final sig = _computeSig(widget.project);
    _signature = sig;

    final paths = <String>{};
    if (widget.project.background.imagePath != null &&
        widget.project.background.imagePath!.isNotEmpty) {
      paths.add(widget.project.background.imagePath!);
    }
    for (final n in widget.project.nodes) {
      if (n.imageData?.imagePath != null &&
          n.imageData!.imagePath!.isNotEmpty) {
        paths.add(n.imageData!.imagePath!);
      }
    }

    final nextImgs = <String, ui.Image>{};
    for (final path in paths) {
      final file = File(path);
      if (!await file.exists()) continue;
      try {
        final bytes = await file.readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 360);
        final frame = await codec.getNextFrame();
        codec.dispose();
        nextImgs[path] = frame.image;
      } catch (_) {}
    }

    final nextSvgs = <String, CachedSvgPicture>{};
    for (final n in widget.project.nodes) {
      final s = n.svgData;
      if (s == null) continue;
      if (s.assetPath != null && s.assetPath!.isNotEmpty) {
        final f = File(s.assetPath!);
        if (await f.exists()) {
          final compiled =
              await SvgPictureLoader.compileSvg(await f.readAsString());
          if (compiled != null) nextSvgs[s.assetPath!] = compiled;
        }
      } else if (s.builtinId != null) {
        final raw = SvgValidator.findBuiltinSvg(s.builtinId);
        if (raw != null) {
          final compiled = await SvgPictureLoader.compileSvg(raw);
          if (compiled != null) nextSvgs['builtin:${s.builtinId}'] = compiled;
        }
      }
    }

    if (!mounted || sig != _signature) {
      for (final img in nextImgs.values) {
        img.dispose();
      }
      for (final s in nextSvgs.values) {
        s.picture.dispose();
      }
      return;
    }

    _disposeAssets();
    setState(() {
      _images = nextImgs;
      _svgs = nextSvgs;
    });
  }

  void _disposeAssets() {
    for (final img in _images.values) {
      img.dispose();
    }
    for (final s in _svgs.values) {
      s.picture.dispose();
    }
    _images = {};
    _svgs = {};
  }

  @override
  void dispose() {
    _disposeAssets();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timing = widget.project.timing;
    final sampleTime = widget.timeOverrideSec ??
        (timing.delaySec +
                timing.entranceDurationSec +
                timing.holdDurationSec * 0.4)
            .clamp(0.0, timing.totalDurationSec);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: CustomPaint(
        painter: _ThumbnailPainter(
          project: widget.project,
          timeSec: sampleTime,
          loadedImages: _images,
          loadedSvgs: _svgs,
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
  final Map<String, CachedSvgPicture> loadedSvgs;

  _ThumbnailPainter({
    required this.project,
    required this.timeSec,
    required this.loadedImages,
    required this.loadedSvgs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    CompositionRenderer.paintFrame(
      canvas,
      size,
      project,
      timeSec,
      loadedImages: loadedImages,
      loadedSvgs: loadedSvgs,
      drawSafeGuides: false,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.timeSec != timeSec ||
        oldDelegate.loadedImages != loadedImages ||
        oldDelegate.loadedSvgs != loadedSvgs;
  }
}
