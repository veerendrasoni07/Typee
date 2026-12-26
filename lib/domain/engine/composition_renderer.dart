import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/core/constants/font_catalog.dart';
import 'package:typemotion/domain/engine/animation_engine.dart';
import 'package:typemotion/domain/engine/effects_renderer.dart';
import 'package:typemotion/domain/engine/layer_evaluator.dart';
import 'package:typemotion/domain/engine/mask_renderer.dart';
import 'package:typemotion/domain/engine/motion_path_evaluator.dart';
import 'package:typemotion/domain/engine/shape_renderer.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';

/// Shared deterministic composition renderer used by BOTH the live preview
/// widget and the offline MP4/GIF/PNG export pipeline.
class CompositionRenderer {
  CompositionRenderer._();

  static void paintFrame(
    Canvas canvas,
    Size targetSize,
    Project project,
    double timeSec, {
    Map<String, ui.Image> loadedImages = const {},
    Map<String, CachedSvgPicture> loadedSvgs = const {},
    bool drawSafeGuides = false,
    bool drawGrid = false,
    bool transparentBackground = false,
    String? selectedLayerId,
  }) {
    if (targetSize.width <= 0 || targetSize.height <= 0) return;

    canvas.save();
    canvas.clipRect(Offset.zero & targetSize);

    // 1. Background (skipped only for transparent PNG exports)
    if (!transparentBackground) {
      _paintBackground(
        canvas,
        targetSize,
        project.background,
        loadedImages,
        timeSec,
      );
    }

    // 2. Evaluate and render layers in Z-order
    final nodes = project.sortedNodes;
    final byId = {for (final n in nodes) n.id: n};
    final shortSide = math.min(targetSize.width, targetSize.height);
    final refScale = shortSide / 1080.0;

    EvaluatedLayerState? selectedEval;
    CompositionLayer? selectedLayer;

    for (final layer in nodes) {
      if (layer.type == LayerType.group) {
        final eval = LayerEvaluator.evaluateWithHierarchy(
          layer,
          byId,
          project.timing,
          timeSec,
        );
        if (layer.id == selectedLayerId && eval.activeInTime) {
          selectedEval = eval;
          selectedLayer = layer;
        }
        continue; // Groups provide transform hierarchy only
      }

      final eval = LayerEvaluator.evaluateWithHierarchy(
        layer,
        byId,
        project.timing,
        timeSec,
      );
      if (!eval.activeInTime || eval.opacity <= 0.002) continue;

      if (layer.id == selectedLayerId) {
        selectedEval = eval;
        selectedLayer = layer;
      }

      final useBlend = layer.blendMode != LayerBlendMode.normal;
      if (useBlend) {
        canvas.saveLayer(
          Offset.zero & targetSize,
          Paint()..blendMode = layer.blendMode.flutterBlendMode,
        );
      }

      MaskRenderer.paintWithMask(
        canvas: canvas,
        canvasSize: targetSize,
        mask: layer.mask,
        overrideProgress: eval.overrideMaskProgress,
        loadedImages: loadedImages,
        drawContent: (maskedCanvas) {
          _paintSingleLayer(
            canvas: maskedCanvas,
            targetSize: targetSize,
            shortSide: shortSide,
            refScale: refScale,
            layer: layer,
            eval: eval,
            loadedImages: loadedImages,
            loadedSvgs: loadedSvgs,
          );
        },
      );

      if (useBlend) {
        canvas.restore();
      }
    }

    // 3. Editor-only overlays (never rendered during export)
    if (drawGrid || project.gridEnabled) {
      _paintGridOverlay(canvas, targetSize);
    }
    if (drawSafeGuides) {
      _paintSafeAreaGuides(canvas, targetSize);
    }
    if (selectedLayer != null && selectedEval != null) {
      _paintSelectionOverlay(
        canvas,
        targetSize,
        shortSide,
        refScale,
        selectedLayer,
        selectedEval,
      );
    }

    canvas.restore();
  }

  static void _paintBackground(
    Canvas canvas,
    Size size,
    BackgroundConfig bg,
    Map<String, ui.Image> loadedImages,
    double timeSec,
  ) {
    final rect = Offset.zero & size;
    final animAngle = bg.animatedGradient
        ? (bg.gradientAngleDeg + timeSec * 36.0 * bg.gradientSpeed) % 360.0
        : bg.gradientAngleDeg;

    switch (bg.type) {
      case BackgroundType.solid:
        canvas.drawRect(rect, Paint()..color = Color(bg.solidColorValue));
      case BackgroundType.linearGradient:
        final colors = bg.gradientColors.map(Color.new).toList();
        final rad = animAngle * math.pi / 180.0;
        final dx = math.cos(rad);
        final dy = math.sin(rad);
        final paint = Paint()
          ..shader = ui.Gradient.linear(
            Offset(
              size.width * (0.5 - 0.5 * dx),
              size.height * (0.5 - 0.5 * dy),
            ),
            Offset(
              size.width * (0.5 + 0.5 * dx),
              size.height * (0.5 + 0.5 * dy),
            ),
            colors,
            _evenStops(colors.length),
          );
        canvas.drawRect(rect, paint);
      case BackgroundType.radialGradient:
        final colors = bg.gradientColors.map(Color.new).toList();
        final cx = bg.animatedGradient
            ? (bg.radialCenterX +
                    math.sin(timeSec * bg.gradientSpeed * 1.4) * 0.12)
                .clamp(0.0, 1.0)
            : bg.radialCenterX;
        final cy = bg.animatedGradient
            ? (bg.radialCenterY +
                    math.cos(timeSec * bg.gradientSpeed * 1.1) * 0.12)
                .clamp(0.0, 1.0)
            : bg.radialCenterY;
        final center = Offset(size.width * cx, size.height * cy);
        final radius = math.max(size.width, size.height) * 0.82;
        final paint = Paint()
          ..shader = ui.Gradient.radial(
            center,
            radius,
            colors,
            _evenStops(colors.length),
          );
        canvas.drawRect(rect, paint);
      case BackgroundType.image:
        canvas.drawRect(rect, Paint()..color = Color(bg.solidColorValue));
        final image = bg.imagePath != null ? loadedImages[bg.imagePath!] : null;
        if (image != null) {
          _paintBackgroundImage(canvas, size, image, bg);
        }
        if (bg.overlayOpacity > 0.001) {
          canvas.drawRect(
            rect,
            Paint()
              ..color = Color(bg.overlayColorValue)
                  .withValues(alpha: bg.overlayOpacity),
          );
        }
    }

    if (bg.patternType != BackgroundPatternType.none &&
        bg.patternOpacity > 0.002) {
      _paintBackgroundPattern(canvas, size, bg);
    }
  }

  static void _paintBackgroundPattern(
    Canvas canvas,
    Size size,
    BackgroundConfig bg,
  ) {
    final shortSide = math.min(size.width, size.height);
    final spacing =
        (44.0 * (shortSide / 1080.0) * bg.patternScale).clamp(12.0, 140.0);
    final paint = Paint()
      ..color =
          Color(bg.patternColorValue).withValues(alpha: bg.patternOpacity);

    switch (bg.patternType) {
      case BackgroundPatternType.none:
        break;
      case BackgroundPatternType.grid:
        paint.strokeWidth = 1.0;
        for (double x = 0; x <= size.width; x += spacing) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
        for (double y = 0; y <= size.height; y += spacing) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case BackgroundPatternType.dots:
        final radius = (spacing * 0.09).clamp(1.2, 6.0);
        for (double y = spacing * 0.5; y < size.height; y += spacing) {
          for (double x = spacing * 0.5; x < size.width; x += spacing) {
            canvas.drawCircle(Offset(x, y), radius, paint);
          }
        }
      case BackgroundPatternType.diagonal:
        paint.strokeWidth = (spacing * 0.08).clamp(1.0, 4.0);
        for (double d = -size.height; d < size.width + size.height; d += spacing) {
          canvas.drawLine(
            Offset(d, 0),
            Offset(d + size.height, size.height),
            paint,
          );
        }
      case BackgroundPatternType.scanlines:
        final lineStep = (spacing * 0.25).clamp(4.0, 16.0);
        paint.strokeWidth = (lineStep * 0.35).clamp(1.0, 3.0);
        for (double y = 0; y < size.height; y += lineStep) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case BackgroundPatternType.noise:
        final step = (spacing * 0.28).clamp(4.0, 14.0);
        int idx = 0;
        for (double y = 0; y < size.height; y += step) {
          for (double x = 0; x < size.width; x += step) {
            idx++;
            final h = math.sin(idx * 12.9898);
            if (h > 0.35) {
              canvas.drawRect(
                Rect.fromLTWH(x, y, step * 0.5, step * 0.5),
                paint,
              );
            }
          }
        }
    }
  }

  static void _paintBackgroundImage(
    Canvas canvas,
    Size canvasSize,
    ui.Image image,
    BackgroundConfig bg,
  ) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    if (imgW <= 0 || imgH <= 0) return;

    final scaleX = canvasSize.width / imgW;
    final scaleY = canvasSize.height / imgH;
    final baseScale = bg.imageFit == ImageFitMode.cover
        ? math.max(scaleX, scaleY)
        : math.min(scaleX, scaleY);
    final finalScale = baseScale * bg.imageScale;

    final drawW = imgW * finalScale;
    final drawH = imgH * finalScale;
    final left = (canvasSize.width - drawW) * 0.5 +
        (bg.imageOffsetX * canvasSize.width * 0.5);
    final top = (canvasSize.height - drawH) * 0.5 +
        (bg.imageOffsetY * canvasSize.height * 0.5);

    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, imgW, imgH),
      Rect.fromLTWH(left, top, drawW, drawH),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  static List<double> _evenStops(int count) {
    if (count <= 1) return [0.0];
    return List.generate(count, (i) => i / (count - 1));
  }

  static void _paintSingleLayer({
    required Canvas canvas,
    required Size targetSize,
    required double shortSide,
    required double refScale,
    required CompositionLayer layer,
    required EvaluatedLayerState eval,
    required Map<String, ui.Image> loadedImages,
    required Map<String, CachedSvgPicture> loadedSvgs,
  }) {
    final frame = eval.presetFrame;
    final centerX = targetSize.width * eval.x + frame.offsetX * shortSide;
    final centerY = targetSize.height * eval.y + frame.offsetY * shortSide;

    // Layer box dimensions in pixels
    final boxSize = _computeLayerPixelSize(targetSize, layer);
    final anchorDx = layer.anchorX * boxSize.width;
    final anchorDy = layer.anchorY * boxSize.height;

    canvas.save();
    canvas.translate(centerX, centerY);
    if (eval.rotationRad.abs() > 0.0001) {
      canvas.rotate(eval.rotationRad);
    }
    if ((eval.scaleX - 1.0).abs() > 0.0001 ||
        (eval.scaleY - 1.0).abs() > 0.0001) {
      canvas.scale(eval.scaleX, eval.scaleY);
    }
    if (anchorDx.abs() > 0.01 || anchorDy.abs() > 0.01) {
      canvas.translate(-anchorDx, -anchorDy);
    }

    // Apply Mask Reveal preset clip if active
    if (frame.maskProgress < 0.999) {
      final pad = 32.0 * refScale;
      final fullRect = Rect.fromCenter(
        center: Offset.zero,
        width: boxSize.width + pad * 2,
        height: boxSize.height + pad * 2,
      );
      final p = frame.maskProgress.clamp(0.0, 1.0);
      Rect clipRect;
      switch (frame.maskDirection) {
        case AnimationDirection.up:
          clipRect = Rect.fromLTWH(
            fullRect.left,
            fullRect.bottom - fullRect.height * p,
            fullRect.width,
            fullRect.height * p,
          );
        case AnimationDirection.down:
          clipRect = Rect.fromLTWH(
            fullRect.left,
            fullRect.top,
            fullRect.width,
            fullRect.height * p,
          );
        case AnimationDirection.left:
          clipRect = Rect.fromLTWH(
            fullRect.right - fullRect.width * p,
            fullRect.top,
            fullRect.width * p,
            fullRect.height,
          );
        case AnimationDirection.right:
          clipRect = Rect.fromLTWH(
            fullRect.left,
            fullRect.top,
            fullRect.width * p,
            fullRect.height,
          );
      }
      canvas.clipRect(clipRect);
    }

    final localBounds = Rect.fromCenter(
      center: Offset.zero,
      width: boxSize.width,
      height: boxSize.height,
    );

    // Combine extra blur from keyframes or blur_reveal preset
    final totalBlur = eval.extraBlur;
    if (totalBlur > 0.25) {
      final sigma = (totalBlur * refScale).clamp(0.2, 40.0);
      canvas.saveLayer(
        localBounds.inflate(sigma * 3 + 32),
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      );
    }

    EffectsRenderer.paintWithEffects(
      canvas: canvas,
      bounds: localBounds,
      effects: layer.effects,
      timeSec: eval.localTimeSec,
      refScale: refScale,
      drawLayer: (fxCanvas) {
        switch (layer.type) {
          case LayerType.text:
            final textLayer = layer.textData;
            if (textLayer != null) {
              _paintTextNode(
                canvas: fxCanvas,
                targetSize: targetSize,
                shortSide: shortSide,
                refScale: refScale,
                layer: textLayer,
                animConfig: layer.animation,
                eval: eval,
              );
            }
          case LayerType.shape:
            final shape = layer.shapeData;
            if (shape != null) {
              ShapeRenderer.paintShape(
                fxCanvas,
                localBounds,
                shape,
                refScale,
                eval.opacity,
                overrideFillColor: eval.overrideFillColor,
                overrideStrokeColor: eval.overrideStrokeColor,
                overrideStrokeWidth: eval.overrideStrokeWidth,
                overrideShadowBlur: eval.overrideShadowBlur,
                gradientShift: eval.gradientShift,
              );
            }
          case LayerType.image:
            final imgData = layer.imageData;
            if (imgData != null) {
              _paintImageNode(
                canvas: fxCanvas,
                bounds: localBounds,
                data: imgData,
                refScale: refScale,
                opacity: eval.opacity,
                loadedImages: loadedImages,
              );
            }
          case LayerType.svg:
            final svgData = layer.svgData;
            if (svgData != null) {
              _paintSvgNode(
                canvas: fxCanvas,
                bounds: localBounds,
                data: svgData,
                opacity: eval.opacity,
                loadedSvgs: loadedSvgs,
              );
            }
          case LayerType.group:
            break;
        }
      },
    );

    if (totalBlur > 0.25) {
      canvas.restore();
    }

    canvas.restore();
  }

  static Size _computeLayerPixelSize(Size canvasSize, CompositionLayer layer) {
    if (layer.type == LayerType.text && layer.textData != null) {
      final t = layer.textData!;
      final shortSide = math.min(canvasSize.width, canvasSize.height);
      final refScale = shortSide / 1080.0;
      final fontSize = (t.fontSize * refScale).clamp(6.0, 420.0);
      final maxW = (canvasSize.width * t.maxWidthFraction)
          .clamp(40.0, canvasSize.width);
      final painter = TextPainter(
        text: TextSpan(
          text: t.text.isEmpty ? ' ' : t.text,
          style: FontCatalog.buildTextStyle(
            family: t.fontFamily,
            fontSize: fontSize,
            weightValue: t.fontWeight,
            color: Colors.white,
            letterSpacing: t.letterSpacing * refScale,
            height: t.lineHeight,
            italic: t.italic,
          ),
        ),
        textAlign: t.textAlign.flutterAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxW);
      return Size(
        math.max(painter.width, 24.0 * refScale),
        math.max(painter.height, 24.0 * refScale),
      );
    }
    return Size(
      canvasSize.width * layer.width,
      canvasSize.height * layer.height,
    );
  }

  static void _paintImageNode({
    required Canvas canvas,
    required Rect bounds,
    required ImageLayerData data,
    required double refScale,
    required double opacity,
    required Map<String, ui.Image> loadedImages,
  }) {
    final image =
        data.imagePath != null ? loadedImages[data.imagePath!] : null;
    final r = math.min(
      data.cornerRadius * refScale,
      math.min(bounds.width, bounds.height) * 0.5,
    );
    final rrect = RRect.fromRectAndRadius(bounds, Radius.circular(r));

    canvas.save();
    canvas.clipRRect(rrect);

    if (image == null) {
      canvas.drawRect(
        bounds,
        Paint()..color = const Color(0xFF1E1E2B).withValues(alpha: opacity),
      );
      canvas.restore();
      return;
    }

    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final srcRect = Rect.fromLTRB(
      imgW * data.cropLeft,
      imgH * data.cropTop,
      imgW * data.cropRight,
      imgH * data.cropBottom,
    );

    final sx = bounds.width / srcRect.width;
    final sy = bounds.height / srcRect.height;
    final scale =
        data.fitMode == ImageFitMode.cover ? math.max(sx, sy) : math.min(sx, sy);
    final drawW = srcRect.width * scale;
    final drawH = srcRect.height * scale;
    final dstRect = Rect.fromCenter(
      center: bounds.center,
      width: drawW,
      height: drawH,
    );

    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()
        ..color = Color.fromRGBO(255, 255, 255, opacity)
        ..filterQuality = FilterQuality.medium,
    );

    if (data.tintOpacity > 0.005) {
      canvas.drawRect(
        bounds,
        Paint()
          ..color = Color(data.tintColorValue)
              .withValues(alpha: data.tintOpacity * opacity),
      );
    }

    canvas.restore();
  }

  static void _paintSvgNode({
    required Canvas canvas,
    required Rect bounds,
    required SvgLayerData data,
    required double opacity,
    required Map<String, CachedSvgPicture> loadedSvgs,
  }) {
    final key = (data.assetPath != null && data.assetPath!.isNotEmpty)
        ? data.assetPath!
        : (data.builtinId != null ? 'builtin:${data.builtinId}' : null);
    final cached = key != null ? loadedSvgs[key] : null;
    if (cached == null || cached.size.width <= 0 || cached.size.height <= 0) {
      canvas.drawRect(
        bounds,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF8B5CF6).withValues(alpha: opacity * 0.6),
      );
      return;
    }

    final sx = bounds.width / cached.size.width;
    final sy = bounds.height / cached.size.height;
    final scale = math.min(sx, sy);

    final needsLayer = opacity < 0.999 || data.tintEnabled;
    if (needsLayer) {
      final paint = Paint()
        ..color = Color.fromRGBO(255, 255, 255, opacity);
      if (data.tintEnabled) {
        paint.colorFilter = ColorFilter.mode(
          Color(data.tintColorValue).withValues(alpha: opacity),
          BlendMode.srcIn,
        );
      }
      canvas.saveLayer(bounds.inflate(8), paint);
    }

    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    canvas.scale(scale, scale);
    canvas.translate(-cached.size.width * 0.5, -cached.size.height * 0.5);
    canvas.drawPicture(cached.picture);
    canvas.restore();

    if (needsLayer) {
      canvas.restore();
    }
  }

  static void _paintTextNode({
    required Canvas canvas,
    required Size targetSize,
    required double shortSide,
    required double refScale,
    required TextLayer layer,
    required AnimationConfig animConfig,
    required EvaluatedLayerState eval,
  }) {
    final text = layer.text;
    if (text.trim().isEmpty || eval.opacity <= 0.002) return;

    final frame = eval.presetFrame;
    final fontSize = (layer.fontSize * refScale).clamp(6.0, 420.0);
    final letterSpacing =
        (layer.letterSpacing + eval.extraLetterSpacing) * refScale;
    final maxWidth =
        (targetSize.width * layer.maxWidthFraction).clamp(40.0, targetSize.width);
    final baseAlpha = eval.opacity.clamp(0.0, 1.0);
    final fillColor = Color(eval.overrideFillColor ?? layer.colorValue)
        .withValues(alpha: baseAlpha);

    final shadowBlurVal = (eval.overrideShadowBlur ?? layer.shadowBlur);
    final shadows = layer.shadowEnabled
        ? [
            Shadow(
              color: Color(layer.shadowColorValue).withValues(
                alpha: Color(layer.shadowColorValue).a * baseAlpha,
              ),
              blurRadius: shadowBlurVal * refScale,
              offset: Offset(
                layer.shadowOffsetX * refScale,
                layer.shadowOffsetY * refScale,
              ),
            ),
          ]
        : null;

    final fillStyle = FontCatalog.buildTextStyle(
      family: layer.fontFamily,
      fontSize: fontSize,
      weightValue: layer.fontWeight,
      color: fillColor,
      letterSpacing: letterSpacing,
      height: layer.lineHeight,
      italic: layer.italic,
      shadows: shadows,
    ).copyWith(
      wordSpacing: layer.wordSpacing != 0.0 ? layer.wordSpacing * refScale : null,
    );

    final fillPainter = TextPainter(
      text: TextSpan(text: text, style: fillStyle),
      textAlign: layer.textAlign.flutterAlign,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);

    final boxW = fillPainter.width;
    final boxH = fillPainter.height;
    if (boxW <= 0 || boxH <= 0) return;

    final topLeft = Offset(-boxW * 0.5, -boxH * 0.5);

    // 1. Optional Text Background Pill
    if (layer.bgEnabled) {
      final pad = layer.bgPadding * refScale;
      final bgRect = Rect.fromLTWH(
        topLeft.dx - pad,
        topLeft.dy - pad * 0.65,
        boxW + pad * 2,
        boxH + pad * 1.3,
      );
      final r = layer.bgCornerRadius * refScale;
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, Radius.circular(r)),
        Paint()
          ..color = Color(layer.bgColorValue).withValues(
            alpha: Color(layer.bgColorValue).a * baseAlpha,
          ),
      );
    }

    // 2. Text Along Path Mode
    if (layer.pathMode != TextPathMode.none) {
      _paintTextOnPath(
        canvas: canvas,
        text: text.replaceAll('\n', ' '),
        layer: layer,
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        refScale: refScale,
        baseAlpha: baseAlpha,
        fillColor: fillColor,
        animConfig: animConfig,
        frame: frame,
      );
      return;
    }

    // 3. Optional 2.5D Extrusion Depth
    if (layer.extrusionEnabled) {
      final depth = (eval.overrideExtrusionDepth ?? layer.extrusionDepth)
          .clamp(1.0, 32.0);
      final steps = depth.round().clamp(2, 20);
      final rad = layer.extrusionAngleDeg * math.pi / 180.0;
      final stepDx = math.cos(rad) * (depth / steps) * refScale * 1.8;
      final stepDy = math.sin(rad) * (depth / steps) * refScale * 1.8;
      final extColor = Color(layer.extrusionColorValue);

      for (int s = steps; s >= 1; s--) {
        final shade = 0.55 + 0.45 * (1.0 - s / steps);
        final stepPainter = TextPainter(
          text: TextSpan(
            text: text,
            style: fillStyle.copyWith(
              color: extColor.withValues(alpha: baseAlpha * shade),
              shadows: const [],
            ),
          ),
          textAlign: layer.textAlign.flutterAlign,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: maxWidth);
        stepPainter.paint(canvas, topLeft + Offset(stepDx * s, stepDy * s));
      }
    }

    // 4. Unit-split / Glitch / Gradient / Standard Fill
    if (frame.unitMode != UnitSplitMode.none) {
      _paintUnitAnimatedText(
        canvas: canvas,
        topLeft: topLeft,
        text: text,
        layer: layer,
        animConfig: animConfig,
        frame: frame,
        basePainter: fillPainter,
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        refScale: refScale,
        shortSide: shortSide,
        baseAlpha: baseAlpha,
        eval: eval,
      );
    } else if (frame.glitchAmount > 0.01) {
      _paintGlitchText(
        canvas: canvas,
        topLeft: topLeft,
        text: text,
        layer: layer,
        basePainter: fillPainter,
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        maxWidth: maxWidth,
        refScale: refScale,
        baseAlpha: baseAlpha,
        glitchAmount: frame.glitchAmount,
        timeFactor: frame.entranceRaw,
      );
    } else if (frame.gradientSweep >= -0.5) {
      _paintGradientSweepText(
        canvas: canvas,
        topLeft: topLeft,
        text: text,
        layer: layer,
        boxW: boxW,
        boxH: boxH,
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        maxWidth: maxWidth,
        refScale: refScale,
        baseAlpha: baseAlpha,
        sweep: frame.gradientSweep,
      );
    } else {
      _paintStrokeAndFill(
        canvas: canvas,
        topLeft: topLeft,
        text: text,
        layer: layer,
        fillPainter: fillPainter,
        boxW: boxW,
        boxH: boxH,
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        maxWidth: maxWidth,
        refScale: refScale,
        baseAlpha: baseAlpha,
        eval: eval,
      );
    }
  }

  static void _paintTextOnPath({
    required Canvas canvas,
    required String text,
    required TextLayer layer,
    required double fontSize,
    required double letterSpacing,
    required double refScale,
    required double baseAlpha,
    required Color fillColor,
    required AnimationConfig animConfig,
    required FrameTransformState frame,
  }) {
    final chars = text.characters.toList();
    if (chars.isEmpty) return;

    final advance = (fontSize * 0.62 + letterSpacing).clamp(4.0, 220.0);
    final totalW = advance * chars.length;
    final curvature = layer.pathCurvature;

    for (int i = 0; i < chars.length; i++) {
      final ch = chars[i];
      if (ch.trim().isEmpty) continue;

      final u = chars.length > 1 ? (i / (chars.length - 1)) - 0.5 : 0.0; // -0.5..0.5
      double px = u * totalW;
      double py = 0.0;
      double angle = 0.0;

      switch (layer.pathMode) {
        case TextPathMode.none:
          break;
        case TextPathMode.arc:
          final arcHeight = curvature * totalW * 0.32;
          py = -arcHeight * (1.0 - 4.0 * u * u);
          final dyDu = 8.0 * arcHeight * u;
          angle = math.atan2(dyDu, totalW);
        case TextPathMode.wave:
          final amp = curvature * fontSize * 0.85;
          final freq = 2.0 * math.pi;
          final phase = u * freq + frame.continuousPhase * 2.5;
          py = math.sin(phase) * amp;
          final dyDx = (math.cos(phase) * amp * freq) / totalW;
          angle = math.atan(dyDx);
        case TextPathMode.circle:
          final radius =
              (totalW / (math.max(0.25, curvature.abs()) * math.pi * 1.4))
                  .clamp(fontSize * 1.5, 900.0 * refScale);
          final sign = curvature >= 0 ? 1.0 : -1.0;
          final theta = (u * totalW) / radius;
          px = radius * math.sin(theta);
          py = sign * (radius - radius * math.cos(theta));
          angle = sign * theta;
      }

      final unitTransform = frame.unitMode != UnitSplitMode.none
          ? AnimationEngine.evaluateUnit(animConfig, frame, i, chars.length)
          : const UnitTransform();
      if (!unitTransform.visible) continue;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(angle + unitTransform.rotationRad);
      if ((unitTransform.scale - 1.0).abs() > 0.001) {
        canvas.scale(unitTransform.scale, unitTransform.scale);
      }

      final style = FontCatalog.buildTextStyle(
        family: layer.fontFamily,
        fontSize: fontSize,
        weightValue: layer.fontWeight,
        color: fillColor.withValues(alpha: baseAlpha * unitTransform.opacity),
        italic: layer.italic,
      );
      final p = TextPainter(
        text: TextSpan(text: ch, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(-p.width * 0.5, -p.height * 0.5));
      canvas.restore();
    }
  }

  static void _paintStrokeAndFill({
    required Canvas canvas,
    required Offset topLeft,
    required String text,
    required TextLayer layer,
    required TextPainter fillPainter,
    required double boxW,
    required double boxH,
    required double fontSize,
    required double letterSpacing,
    required double maxWidth,
    required double refScale,
    required double baseAlpha,
    required EvaluatedLayerState eval,
  }) {
    final strokeW = eval.overrideStrokeWidth ?? layer.strokeWidth;
    if (layer.strokeEnabled && strokeW > 0.1) {
      final strokeColor = Color(eval.overrideStrokeColor ?? layer.strokeColorValue)
          .withValues(alpha: baseAlpha);
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * refScale * 2.0
        ..strokeJoin = StrokeJoin.round
        ..color = strokeColor;
      final strokeStyle = FontCatalog.buildTextStyle(
        family: layer.fontFamily,
        fontSize: fontSize,
        weightValue: layer.fontWeight,
        color: strokeColor,
        letterSpacing: letterSpacing,
        height: layer.lineHeight,
        italic: layer.italic,
        foreground: strokePaint,
      ).copyWith(
        wordSpacing: layer.wordSpacing != 0.0 ? layer.wordSpacing * refScale : null,
      );
      final strokePainter = TextPainter(
        text: TextSpan(text: text, style: strokeStyle),
        textAlign: layer.textAlign.flutterAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      strokePainter.paint(canvas, topLeft);
    }

    if (layer.gradientEnabled && layer.gradientColors.length >= 2) {
      final shift = layer.gradientAnimated
          ? (eval.localTimeSec * 0.65) % 1.0
          : eval.gradientShift;
      final rad = (layer.gradientAngleDeg + shift * 360.0) * math.pi / 180.0;
      final dx = math.cos(rad);
      final dy = math.sin(rad);
      final colors = layer.gradientColors
          .map((c) => Color(c).withValues(alpha: baseAlpha))
          .toList();
      final center = topLeft + Offset(boxW * 0.5, boxH * 0.5);
      final gradPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(center.dx - boxW * 0.5 * dx, center.dy - boxH * 0.5 * dy),
          Offset(center.dx + boxW * 0.5 * dx, center.dy + boxH * 0.5 * dy),
          colors,
          _evenStops(colors.length),
        );
      final gradStyle = FontCatalog.buildTextStyle(
        family: layer.fontFamily,
        fontSize: fontSize,
        weightValue: layer.fontWeight,
        color: Colors.white,
        letterSpacing: letterSpacing,
        height: layer.lineHeight,
        italic: layer.italic,
        foreground: gradPaint,
      ).copyWith(
        wordSpacing: layer.wordSpacing != 0.0 ? layer.wordSpacing * refScale : null,
      );
      final gp = TextPainter(
        text: TextSpan(text: text, style: gradStyle),
        textAlign: layer.textAlign.flutterAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      gp.paint(canvas, topLeft);
    } else {
      fillPainter.paint(canvas, topLeft);
    }
  }

  static void _paintGradientSweepText({
    required Canvas canvas,
    required Offset topLeft,
    required String text,
    required TextLayer layer,
    required double boxW,
    required double boxH,
    required double fontSize,
    required double letterSpacing,
    required double maxWidth,
    required double refScale,
    required double baseAlpha,
    required double sweep,
  }) {
    final baseColor = Color(layer.colorValue).withValues(alpha: baseAlpha);
    final dimColor = baseColor.withValues(alpha: baseAlpha * 0.25);
    final highlight = const Color(0xFFA78BFA).withValues(alpha: baseAlpha);

    final startX = topLeft.dx + (sweep - 0.35) * boxW;
    final endX = topLeft.dx + (sweep + 0.35) * boxW;

    final shaderPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(startX, topLeft.dy),
        Offset(endX, topLeft.dy + boxH * 0.25),
        [baseColor, highlight, dimColor],
        [0.0, 0.45, 1.0],
      );

    final style = FontCatalog.buildTextStyle(
      family: layer.fontFamily,
      fontSize: fontSize,
      weightValue: layer.fontWeight,
      color: baseColor,
      letterSpacing: letterSpacing,
      height: layer.lineHeight,
      italic: layer.italic,
      foreground: shaderPaint,
    );
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: layer.textAlign.flutterAlign,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, topLeft);
  }

  static void _paintGlitchText({
    required Canvas canvas,
    required Offset topLeft,
    required String text,
    required TextLayer layer,
    required TextPainter basePainter,
    required double fontSize,
    required double letterSpacing,
    required double maxWidth,
    required double refScale,
    required double baseAlpha,
    required double glitchAmount,
    required double timeFactor,
  }) {
    final seed = (timeFactor * 60.0).floor();
    final jitterX = math.sin(seed * 12.9898) * 18.0 * refScale * glitchAmount;
    final jitterY = math.cos(seed * 78.233) * 4.0 * refScale * glitchAmount;

    void drawChannel(Color color, Offset delta) {
      final style = FontCatalog.buildTextStyle(
        family: layer.fontFamily,
        fontSize: fontSize,
        weightValue: layer.fontWeight,
        color: color.withValues(alpha: baseAlpha * 0.72),
        letterSpacing: letterSpacing,
        height: layer.lineHeight,
        italic: layer.italic,
      );
      final p = TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: layer.textAlign.flutterAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      p.paint(canvas, topLeft + delta);
    }

    drawChannel(const Color(0xFF38BDF8), Offset(-jitterX, jitterY));
    drawChannel(const Color(0xFFF43F5E), Offset(jitterX, -jitterY));
    basePainter.paint(canvas, topLeft);
  }

  static void _paintUnitAnimatedText({
    required Canvas canvas,
    required Offset topLeft,
    required String text,
    required TextLayer layer,
    required AnimationConfig animConfig,
    required FrameTransformState frame,
    required TextPainter basePainter,
    required double fontSize,
    required double letterSpacing,
    required double refScale,
    required double shortSide,
    required double baseAlpha,
    required EvaluatedLayerState eval,
  }) {
    // Choose split mode respecting layer's staggerScope when stagger presets are used
    final List<TextRange> ranges;
    if (frame.unitMode == UnitSplitMode.word) {
      ranges = _extractWordRanges(text);
    } else if (layer.staggerScope == StaggerScope.line) {
      ranges = _extractLineRanges(text);
    } else {
      ranges = _extractCharRanges(text);
    }

    if (ranges.isEmpty) {
      basePainter.paint(canvas, topLeft);
      return;
    }

    Offset? lastVisibleRightCenter;
    final total = ranges.length;

    for (int i = 0; i < total; i++) {
      final range = ranges[i];
      final boxes = basePainter.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
      );
      if (boxes.isEmpty) continue;

      final seqIndex = _mapSequenceIndex(i, total, layer.staggerSequence);
      final unitText = text.substring(range.start, range.end);
      final transform = AnimationEngine.evaluateUnit(
        animConfig,
        frame,
        seqIndex,
        total,
      );
      if (!transform.visible) continue;

      final box = boxes.first;
      final unitRect = Rect.fromLTRB(
        box.left,
        box.top,
        boxes.last.right,
        box.bottom,
      );

      final unitCenter = Offset(
        topLeft.dx + unitRect.center.dx + transform.offsetX * shortSide,
        topLeft.dy + unitRect.center.dy + transform.offsetY * shortSide,
      );
      lastVisibleRightCenter = Offset(
        topLeft.dx + unitRect.right + transform.offsetX * shortSide,
        topLeft.dy + unitRect.top + unitRect.height * 0.12,
      );

      final unitAlpha = (baseAlpha * transform.opacity).clamp(0.0, 1.0);
      final unitColor = Color(eval.overrideFillColor ?? layer.colorValue)
          .withValues(alpha: unitAlpha);

      final shadows = layer.shadowEnabled
          ? [
              Shadow(
                color: Color(layer.shadowColorValue).withValues(
                  alpha: Color(layer.shadowColorValue).a * unitAlpha,
                ),
                blurRadius: (eval.overrideShadowBlur ?? layer.shadowBlur) * refScale,
                offset: Offset(
                  layer.shadowOffsetX * refScale,
                  layer.shadowOffsetY * refScale,
                ),
              ),
            ]
          : null;

      canvas.save();
      canvas.translate(unitCenter.dx, unitCenter.dy);
      if (transform.rotationRad.abs() > 0.0001) {
        canvas.rotate(transform.rotationRad);
      }
      if ((transform.scale - 1.0).abs() > 0.0001) {
        canvas.scale(transform.scale, transform.scale);
      }

      final drawOffset = Offset(-unitRect.width * 0.5, -unitRect.height * 0.5);
      final strokeW = eval.overrideStrokeWidth ?? layer.strokeWidth;

      if (layer.strokeEnabled && strokeW > 0.1) {
        final strokeColor =
            Color(eval.overrideStrokeColor ?? layer.strokeColorValue)
                .withValues(alpha: unitAlpha);
        final strokePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * refScale * 2.0
          ..strokeJoin = StrokeJoin.round
          ..color = strokeColor;
        final strokeStyle = FontCatalog.buildTextStyle(
          family: layer.fontFamily,
          fontSize: fontSize,
          weightValue: layer.fontWeight,
          color: strokeColor,
          letterSpacing: letterSpacing,
          height: layer.lineHeight,
          italic: layer.italic,
          foreground: strokePaint,
        );
        final sp = TextPainter(
          text: TextSpan(text: unitText, style: strokeStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        sp.paint(canvas, drawOffset);
      }

      final unitStyle = FontCatalog.buildTextStyle(
        family: layer.fontFamily,
        fontSize: fontSize,
        weightValue: layer.fontWeight,
        color: unitColor,
        letterSpacing: letterSpacing,
        height: layer.lineHeight,
        italic: layer.italic,
        shadows: shadows,
      );
      final up = TextPainter(
        text: TextSpan(text: unitText, style: unitStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      up.paint(canvas, drawOffset);

      canvas.restore();
    }

    if (frame.showTypewriterCursor && lastVisibleRightCenter != null) {
      final caretPaint = Paint()
        ..color = Color(layer.colorValue).withValues(alpha: baseAlpha)
        ..strokeWidth = math.max(2.0, fontSize * 0.06);
      canvas.drawLine(
        lastVisibleRightCenter,
        lastVisibleRightCenter + Offset(0, fontSize * 0.95),
        caretPaint,
      );
    }
  }

  static int _mapSequenceIndex(int index, int total, StaggerSequence seq) {
    if (total <= 1) return index;
    switch (seq) {
      case StaggerSequence.forward:
        return index;
      case StaggerSequence.reverse:
        return total - 1 - index;
      case StaggerSequence.centerOut:
        final center = (total - 1) * 0.5;
        return ((index - center).abs() * 2.0).round().clamp(0, total - 1);
      case StaggerSequence.random:
        return (index * 7 + 3) % total;
    }
  }

  static List<TextRange> _extractCharRanges(String text) {
    final ranges = <TextRange>[];
    final iter = text.characters.iterator;
    int offset = 0;
    while (iter.moveNext()) {
      final ch = iter.current;
      final nextOffset = offset + ch.length;
      if (ch.trim().isNotEmpty) {
        ranges.add(TextRange(start: offset, end: nextOffset));
      }
      offset = nextOffset;
    }
    return ranges;
  }

  static List<TextRange> _extractWordRanges(String text) {
    final ranges = <TextRange>[];
    final regex = RegExp(r'\S+');
    for (final match in regex.allMatches(text)) {
      ranges.add(TextRange(start: match.start, end: match.end));
    }
    return ranges;
  }

  static List<TextRange> _extractLineRanges(String text) {
    final ranges = <TextRange>[];
    int start = 0;
    for (final line in text.split('\n')) {
      final end = start + line.length;
      if (line.trim().isNotEmpty) {
        ranges.add(TextRange(start: start, end: end));
      }
      start = end + 1;
    }
    return ranges;
  }

  static void _paintGridOverlay(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 0.8;
    final step = math.min(size.width, size.height) / 8.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  static void _paintSafeAreaGuides(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = const Color(0x5538BDF8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final marginRect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.10,
      size.width * 0.84,
      size.height * 0.80,
    );
    canvas.drawRect(marginRect, guidePaint);

    final centerPaint = Paint()
      ..color = const Color(0x388B5CF6)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(size.width * 0.5, 0),
      Offset(size.width * 0.5, size.height),
      centerPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      centerPaint,
    );
  }

  static void _paintSelectionOverlay(
    Canvas canvas,
    Size targetSize,
    double shortSide,
    double refScale,
    CompositionLayer layer,
    EvaluatedLayerState eval,
  ) {
    // Draw motion path spline if enabled
    if (layer.motionPath != null && layer.motionPath!.enabled) {
      final path = MotionPathEvaluator.buildPixelPath(
        layer.motionPath!,
        targetSize,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xAA38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      for (final pt in layer.motionPath!.points) {
        canvas.drawCircle(
          Offset(pt.x * targetSize.width, pt.y * targetSize.height),
          5.0,
          Paint()..color = const Color(0xFF38BDF8),
        );
      }
    }

    final frame = eval.presetFrame;
    final centerX = targetSize.width * eval.x + frame.offsetX * shortSide;
    final centerY = targetSize.height * eval.y + frame.offsetY * shortSide;
    final boxSize = _computeLayerPixelSize(targetSize, layer);

    canvas.save();
    canvas.translate(centerX, centerY);
    if (eval.rotationRad.abs() > 0.0001) {
      canvas.rotate(eval.rotationRad);
    }
    canvas.scale(eval.scaleX, eval.scaleY);

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: boxSize.width + 16 * refScale,
      height: boxSize.height + 16 * refScale,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFF8B5CF6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Corner handles
    final handlePaint = Paint()..color = Colors.white;
    final handleBorder = Paint()
      ..color = const Color(0xFF8B5CF6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.drawCircle(corner, 4.5, handlePaint);
      canvas.drawCircle(corner, 4.5, handleBorder);
    }
    canvas.restore();
  }
}
