import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/core/constants/font_catalog.dart';
import 'package:typemotion/domain/engine/animation_engine.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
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
    bool drawSafeGuides = false,
  }) {
    if (targetSize.width <= 0 || targetSize.height <= 0) return;

    canvas.save();
    canvas.clipRect(Offset.zero & targetSize);

    // 1. Background
    _paintBackground(
      canvas,
      targetSize,
      project.background,
      loadedImages,
    );

    // 2. Evaluate deterministic animation transform at timeSec
    final frameState = AnimationEngine.evaluateFrame(
      project.animation,
      project.timing,
      timeSec,
    );

    // 3. Paint text layers
    for (final layer in project.layers) {
      _paintTextLayer(
        canvas,
        targetSize,
        layer,
        project.animation,
        frameState,
      );
    }

    // 4. Optional editor-only safe-area guides (never active during export)
    if (drawSafeGuides) {
      _paintSafeAreaGuides(canvas, targetSize);
    }

    canvas.restore();
  }

  static void _paintBackground(
    Canvas canvas,
    Size size,
    BackgroundConfig bg,
    Map<String, ui.Image> loadedImages,
  ) {
    final rect = Offset.zero & size;

    switch (bg.type) {
      case BackgroundType.solid:
        canvas.drawRect(
          rect,
          Paint()..color = Color(bg.solidColorValue),
        );
      case BackgroundType.linearGradient:
        final colors = bg.gradientColors.map(Color.new).toList();
        final rad = bg.gradientAngleDeg * math.pi / 180.0;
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
        final center = Offset(
          size.width * bg.radialCenterX,
          size.height * bg.radialCenterY,
        );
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
        final image =
            bg.imagePath != null ? loadedImages[bg.imagePath!] : null;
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
    final left =
        (canvasSize.width - drawW) * 0.5 + (bg.imageOffsetX * canvasSize.width * 0.5);
    final top =
        (canvasSize.height - drawH) * 0.5 + (bg.imageOffsetY * canvasSize.height * 0.5);

    final src = Rect.fromLTWH(0, 0, imgW, imgH);
    final dst = Rect.fromLTWH(left, top, drawW, drawH);
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  static List<double> _evenStops(int count) {
    if (count <= 1) return [0.0];
    return List.generate(count, (i) => i / (count - 1));
  }

  static void _paintTextLayer(
    Canvas canvas,
    Size size,
    TextLayer layer,
    AnimationConfig animConfig,
    FrameTransformState frame,
  ) {
    final text = layer.text;
    if (text.trim().isEmpty || frame.opacity <= 0.002 || layer.opacity <= 0.002) {
      return;
    }

    final shortSide = math.min(size.width, size.height);
    final refScale = shortSide / 1080.0;
    final fontSize = (layer.fontSize * refScale).clamp(6.0, 420.0);
    final letterSpacing =
        (layer.letterSpacing + frame.letterSpacingDelta) * refScale;
    final maxWidth = (size.width * layer.maxWidthFraction).clamp(40.0, size.width);

    final baseAlpha = (layer.opacity * frame.opacity).clamp(0.0, 1.0);
    final fillColor = Color(layer.colorValue).withValues(alpha: baseAlpha);

    final shadows = layer.shadowEnabled
        ? [
            Shadow(
              color: Color(layer.shadowColorValue).withValues(
                alpha: Color(layer.shadowColorValue).a * baseAlpha,
              ),
              blurRadius: layer.shadowBlur * refScale,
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
    );

    final fillPainter = TextPainter(
      text: TextSpan(text: text, style: fillStyle),
      textAlign: layer.textAlign.flutterAlign,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);

    final boxW = fillPainter.width;
    final boxH = fillPainter.height;
    if (boxW <= 0 || boxH <= 0) return;

    final centerX = size.width * layer.x + frame.offsetX * shortSide;
    final centerY = size.height * layer.y + frame.offsetY * shortSide;
    final totalRotation = (layer.rotationDeg * math.pi / 180.0) + frame.rotationRad;

    canvas.save();
    canvas.translate(centerX, centerY);
    if (totalRotation.abs() > 0.0001) {
      canvas.rotate(totalRotation);
    }
    if ((frame.scale - 1.0).abs() > 0.0001) {
      canvas.scale(frame.scale, frame.scale);
    }

    // Apply Mask Reveal clip if active
    if (frame.maskProgress < 0.999) {
      final pad = 24.0 * refScale;
      final fullRect = Rect.fromLTWH(
        -boxW * 0.5 - pad,
        -boxH * 0.5 - pad,
        boxW + pad * 2,
        boxH + pad * 2,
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

    // Apply Blur Reveal / Exit layer if blur > 0.2
    final useBlurLayer = frame.blurSigma > 0.25;
    if (useBlurLayer) {
      final blurPad = frame.blurSigma * 3.0 + 32.0 * refScale;
      canvas.saveLayer(
        Rect.fromLTWH(
          -boxW * 0.5 - blurPad,
          -boxH * 0.5 - blurPad,
          boxW + blurPad * 2,
          boxH + blurPad * 2,
        ),
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: frame.blurSigma * refScale.clamp(0.4, 2.0),
            sigmaY: frame.blurSigma * refScale.clamp(0.4, 2.0),
          ),
      );
    }

    final topLeft = Offset(-boxW * 0.5, -boxH * 0.5);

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
        fontSize: fontSize,
        letterSpacing: letterSpacing,
        maxWidth: maxWidth,
        refScale: refScale,
        baseAlpha: baseAlpha,
      );
    }

    if (useBlurLayer) {
      canvas.restore();
    }

    canvas.restore();
  }

  static void _paintStrokeAndFill({
    required Canvas canvas,
    required Offset topLeft,
    required String text,
    required TextLayer layer,
    required TextPainter fillPainter,
    required double fontSize,
    required double letterSpacing,
    required double maxWidth,
    required double refScale,
    required double baseAlpha,
  }) {
    if (layer.strokeEnabled && layer.strokeWidth > 0.1) {
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = layer.strokeWidth * refScale * 2.0
        ..strokeJoin = StrokeJoin.round
        ..color = Color(layer.strokeColorValue).withValues(alpha: baseAlpha);
      final strokeStyle = FontCatalog.buildTextStyle(
        family: layer.fontFamily,
        fontSize: fontSize,
        weightValue: layer.fontWeight,
        color: Color(layer.strokeColorValue),
        letterSpacing: letterSpacing,
        height: layer.lineHeight,
        italic: layer.italic,
        foreground: strokePaint,
      );
      final strokePainter = TextPainter(
        text: TextSpan(text: text, style: strokeStyle),
        textAlign: layer.textAlign.flutterAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      strokePainter.paint(canvas, topLeft);
    }

    fillPainter.paint(canvas, topLeft);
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
    // Deterministic pseudo-random slice jitter based on frame entranceRaw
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
  }) {
    final ranges = frame.unitMode == UnitSplitMode.word
        ? _extractWordRanges(text)
        : _extractCharRanges(text);

    if (ranges.isEmpty) {
      basePainter.paint(canvas, topLeft);
      return;
    }

    Offset? lastVisibleRightCenter;

    for (int i = 0; i < ranges.length; i++) {
      final range = ranges[i];
      final boxes = basePainter.getBoxesForSelection(
        TextSelection(baseOffset: range.start, extentOffset: range.end),
      );
      if (boxes.isEmpty) continue;

      final unitText = text.substring(range.start, range.end);
      final transform = AnimationEngine.evaluateUnit(
        animConfig,
        frame,
        i,
        ranges.length,
      );
      if (!transform.visible) continue;

      // Union box for multi-box segments on the same line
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

      final unitAlpha = (layer.opacity * transform.opacity).clamp(0.0, 1.0);
      final unitColor = Color(layer.colorValue).withValues(alpha: unitAlpha);

      final shadows = layer.shadowEnabled
          ? [
              Shadow(
                color: Color(layer.shadowColorValue).withValues(
                  alpha: Color(layer.shadowColorValue).a * unitAlpha,
                ),
                blurRadius: layer.shadowBlur * refScale,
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

      if (layer.strokeEnabled && layer.strokeWidth > 0.1) {
        final strokePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = layer.strokeWidth * refScale * 2.0
          ..strokeJoin = StrokeJoin.round
          ..color = Color(layer.strokeColorValue).withValues(alpha: unitAlpha);
        final strokeStyle = FontCatalog.buildTextStyle(
          family: layer.fontFamily,
          fontSize: fontSize,
          weightValue: layer.fontWeight,
          color: Color(layer.strokeColorValue),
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

    // Typewriter caret
    if (frame.showTypewriterCursor && lastVisibleRightCenter != null) {
      final caretPaint = Paint()
        ..color = Color(layer.colorValue).withValues(alpha: layer.opacity)
        ..strokeWidth = math.max(2.0, fontSize * 0.06);
      canvas.drawLine(
        lastVisibleRightCenter,
        lastVisibleRightCenter + Offset(0, fontSize * 0.95),
        caretPaint,
      );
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

  static void _paintSafeAreaGuides(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = const Color(0x5538BDF8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // 10% margin safe box
    final marginRect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.10,
      size.width * 0.84,
      size.height * 0.80,
    );
    canvas.drawRect(marginRect, guidePaint);

    // Center crosshairs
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
}
