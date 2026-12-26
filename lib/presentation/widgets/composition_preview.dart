import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/project.dart';

class CompositionPreview extends StatefulWidget {
  final Project project;
  final double currentTimeSec;
  final bool isPlaying;
  final bool showSafeGuides;
  final String? selectedLayerId;
  final void Function(double dtSec) onTick;
  final void Function(double dxFrac, double dyFrac)? onDragDelta;
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;
  final ValueChanged<String>? onTapLayer;
  final double previewScale;

  const CompositionPreview({
    super.key,
    required this.project,
    required this.currentTimeSec,
    required this.isPlaying,
    required this.showSafeGuides,
    this.selectedLayerId,
    required this.onTick,
    this.onDragDelta,
    this.onDragStart,
    this.onDragEnd,
    this.onTapLayer,
    this.previewScale = 1.0,
  });

  @override
  State<CompositionPreview> createState() => _CompositionPreviewState();
}

class _CompositionPreviewState extends State<CompositionPreview>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration? _lastElapsed;
  Map<String, ui.Image> _loadedImages = {};
  Map<String, CachedSvgPicture> _loadedSvgs = {};
  String _assetSignature = '';
  final TransformationController _zoomController = TransformationController();
  double _currentZoom = 1.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_handleTick);
    if (widget.isPlaying) {
      _ticker.start();
    }
    _syncAssets();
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

    final nextSig = _computeAssetSignature(widget.project);
    if (nextSig != _assetSignature) {
      _syncAssets();
    }
  }

  String _computeAssetSignature(Project project) {
    final parts = <String>[project.background.imagePath ?? ''];
    for (final n in project.nodes) {
      if (n.imageData?.imagePath != null) {
        parts.add('img:${n.imageData!.imagePath}');
      }
      if (n.mask.maskImagePath != null) {
        parts.add('msk:${n.mask.maskImagePath}');
      }
      if (n.svgData != null) {
        parts.add(
          'svg:${n.svgData!.assetPath ?? ""}:${n.svgData!.builtinId ?? ""}',
        );
      }
    }
    return parts.join('|');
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

  Future<void> _syncAssets() async {
    final sig = _computeAssetSignature(widget.project);
    _assetSignature = sig;

    // Collect image paths
    final imgPaths = <String>{};
    if (widget.project.background.imagePath != null &&
        widget.project.background.imagePath!.isNotEmpty) {
      imgPaths.add(widget.project.background.imagePath!);
    }
    for (final n in widget.project.nodes) {
      if (n.imageData?.imagePath != null &&
          n.imageData!.imagePath!.isNotEmpty) {
        imgPaths.add(n.imageData!.imagePath!);
      }
      if (n.mask.maskImagePath != null && n.mask.maskImagePath!.isNotEmpty) {
        imgPaths.add(n.mask.maskImagePath!);
      }
    }

    final nextImages = <String, ui.Image>{};
    final targetW = (1080 * widget.previewScale).round().clamp(360, 1080);
    for (final path in imgPaths) {
      final existing = _loadedImages[path];
      if (existing != null) {
        nextImages[path] = existing;
        continue;
      }
      final file = File(path);
      if (!await file.exists()) continue;
      try {
        final bytes = await file.readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: targetW);
        final frame = await codec.getNextFrame();
        codec.dispose();
        nextImages[path] = frame.image;
      } catch (_) {}
    }

    // Dispose unused old images
    for (final entry in _loadedImages.entries) {
      if (!nextImages.containsKey(entry.key)) {
        entry.value.dispose();
      }
    }

    // Compile SVGs
    final nextSvgs = <String, CachedSvgPicture>{};
    for (final n in widget.project.nodes) {
      final s = n.svgData;
      if (s == null) continue;
      if (s.assetPath != null && s.assetPath!.isNotEmpty) {
        final key = s.assetPath!;
        if (_loadedSvgs.containsKey(key)) {
          nextSvgs[key] = _loadedSvgs[key]!;
        } else {
          String? raw = s.svgContent;
          if (raw == null || raw.isEmpty) {
            final f = File(key);
            if (await f.exists()) raw = await f.readAsString();
          }
          if (raw != null) {
            final compiled = await SvgPictureLoader.compileSvg(raw);
            if (compiled != null) nextSvgs[key] = compiled;
          }
        }
      } else if (s.builtinId != null) {
        final key = 'builtin:${s.builtinId}';
        if (_loadedSvgs.containsKey(key)) {
          nextSvgs[key] = _loadedSvgs[key]!;
        } else {
          final raw = SvgValidator.findBuiltinSvg(s.builtinId);
          if (raw != null) {
            final compiled = await SvgPictureLoader.compileSvg(raw);
            if (compiled != null) nextSvgs[key] = compiled;
          }
        }
      }
    }

    for (final entry in _loadedSvgs.entries) {
      if (!nextSvgs.containsKey(entry.key)) {
        entry.value.picture.dispose();
      }
    }

    if (!mounted) {
      for (final img in nextImages.values) {
        if (!_loadedImages.containsValue(img)) img.dispose();
      }
      for (final svg in nextSvgs.values) {
        if (!_loadedSvgs.containsValue(svg)) svg.picture.dispose();
      }
      return;
    }

    setState(() {
      _loadedImages = nextImages;
      _loadedSvgs = nextSvgs;
    });
  }

  void _handleTapDown(TapDownDetails details, double canvasW, double canvasH) {
    if (widget.onTapLayer == null) return;
    final tapX = details.localPosition.dx / canvasW;
    final tapY = details.localPosition.dy / canvasH;

    // Hit-test topmost non-group visible layer near tap point
    final nodes = widget.project.sortedNodes.reversed;
    CompositionLayer? hit;
    double bestDist = 0.22;
    for (final node in nodes) {
      if (!node.visible || node.type == LayerType.group) continue;
      final d = (node.x - tapX).abs() + (node.y - tapY).abs();
      if (d < bestDist) {
        bestDist = d;
        hit = node;
      }
    }
    if (hit != null) {
      widget.onTapLayer!(hit.id);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _zoomController.dispose();
    for (final img in _loadedImages.values) {
      img.dispose();
    }
    for (final svg in _loadedSvgs.values) {
      svg.picture.dispose();
    }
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

        return Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              transformationController: _zoomController,
              minScale: 0.85,
              maxScale: 3.5,
              panEnabled: _currentZoom > 1.05,
              onInteractionEnd: (_) {
                final scale = _zoomController.value.getMaxScaleOnAxis();
                if ((scale - _currentZoom).abs() > 0.02) {
                  setState(() => _currentZoom = scale);
                }
              },
              child: Center(
                child: GestureDetector(
                  onTapDown: (d) => _handleTapDown(d, canvasW, canvasH),
                  onPanStart: widget.onDragDelta != null
                      ? (_) => widget.onDragStart?.call()
                      : null,
                  onPanUpdate: widget.onDragDelta != null
                      ? (details) {
                          widget.onDragDelta!(
                            details.delta.dx / (canvasW * _currentZoom),
                            details.delta.dy / (canvasH * _currentZoom),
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
                        loadedSvgs: _loadedSvgs,
                        showSafeGuides: widget.showSafeGuides,
                        selectedLayerId: widget.selectedLayerId,
                      ),
                      isComplex: true,
                      willChange: widget.isPlaying,
                    ),
                  ),
                ),
              ),
            ),
            if (_currentZoom > 1.08)
              Positioned(
                right: 6,
                bottom: 6,
                child: GestureDetector(
                  onTap: () {
                    _zoomController.value = Matrix4.identity();
                    setState(() => _currentZoom = 1.0);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${_currentZoom.toStringAsFixed(1)}× Reset',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.primaryBright,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CompositionPainter extends CustomPainter {
  final Project project;
  final double timeSec;
  final Map<String, ui.Image> loadedImages;
  final Map<String, CachedSvgPicture> loadedSvgs;
  final bool showSafeGuides;
  final String? selectedLayerId;

  _CompositionPainter({
    required this.project,
    required this.timeSec,
    required this.loadedImages,
    required this.loadedSvgs,
    required this.showSafeGuides,
    required this.selectedLayerId,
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
      drawSafeGuides: showSafeGuides,
      selectedLayerId: selectedLayerId,
    );
  }

  @override
  bool shouldRepaint(covariant _CompositionPainter oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.timeSec != timeSec ||
        oldDelegate.loadedImages != loadedImages ||
        oldDelegate.loadedSvgs != loadedSvgs ||
        oldDelegate.showSafeGuides != showSafeGuides ||
        oldDelegate.selectedLayerId != selectedLayerId;
  }
}
