import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/core/constants/font_catalog.dart';
import 'package:typemotion/domain/models/mask_config.dart';

class MaskRenderer {
  MaskRenderer._();

  static void paintWithMask({
    required Canvas canvas,
    required Size canvasSize,
    required MaskConfig mask,
    required double? overrideProgress,
    required Map<String, ui.Image> loadedImages,
    required void Function(Canvas canvas) drawContent,
  }) {
    if (mask.type == MaskShapeType.none) {
      drawContent(canvas);
      return;
    }

    final fullRect = Offset.zero & canvasSize;
    final progress = (overrideProgress ?? mask.progress).clamp(0.0, 1.0);
    if (progress <= 0.002 && !mask.inverted) {
      return;
    }

    // Use saveLayer + dstIn (or dstOut when inverted) so feathering, text masks,
    // image masks, and custom paths work identically in preview & export.
    canvas.saveLayer(fullRect, Paint());
    drawContent(canvas);

    final maskPaint = Paint()
      ..blendMode = mask.inverted ? BlendMode.dstOut : BlendMode.dstIn;
    if (mask.feather > 0.25) {
      final refScale = math.min(canvasSize.width, canvasSize.height) / 1080.0;
      final sigma = (mask.feather * refScale).clamp(0.2, 48.0);
      maskPaint.imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
    }

    canvas.saveLayer(fullRect, maskPaint);

    final cx = canvasSize.width * mask.x;
    final cy = canvasSize.height * mask.y;
    final w = canvasSize.width * mask.width * progress;
    final h = canvasSize.height * mask.height * progress;
    final refScale = math.min(canvasSize.width, canvasSize.height) / 1080.0;

    canvas.save();
    canvas.translate(cx, cy);
    if (mask.rotationDeg.abs() > 0.01) {
      canvas.rotate(mask.rotationDeg * math.pi / 180.0);
    }

    final maskRect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final fillPaint = Paint()..color = Colors.white;

    switch (mask.type) {
      case MaskShapeType.none:
        break;
      case MaskShapeType.rectangle:
        final r = math.min(
          mask.cornerRadius * refScale,
          math.min(w, h) * 0.5,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(maskRect, Radius.circular(r)),
          fillPaint,
        );
      case MaskShapeType.circle:
        final d = math.min(w, h);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: d, height: d),
          fillPaint,
        );
      case MaskShapeType.ellipse:
        canvas.drawOval(maskRect, fillPaint);
      case MaskShapeType.customPath:
        final pts = mask.customPoints;
        if (pts.length >= 3) {
          final path = Path();
          path.moveTo(
            (pts.first.x - 0.5) * canvasSize.width * progress,
            (pts.first.y - 0.5) * canvasSize.height * progress,
          );
          for (int i = 1; i < pts.length; i++) {
            path.lineTo(
              (pts[i].x - 0.5) * canvasSize.width * progress,
              (pts[i].y - 0.5) * canvasSize.height * progress,
            );
          }
          path.close();
          canvas.drawPath(path, fillPaint);
        }
      case MaskShapeType.textMask:
        final label = mask.maskText.trim().isEmpty ? 'MASK' : mask.maskText;
        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: FontCatalog.buildTextStyle(
              family: 'Anton',
              fontSize: (160.0 * refScale * progress).clamp(12.0, 420.0),
              weightValue: 700,
              color: Colors.white,
            ),
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: canvasSize.width * 0.92);
        painter.paint(
          canvas,
          Offset(-painter.width * 0.5, -painter.height * 0.5),
        );
      case MaskShapeType.imageMask:
        final img =
            mask.maskImagePath != null ? loadedImages[mask.maskImagePath!] : null;
        if (img != null) {
          canvas.drawImageRect(
            img,
            Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
            maskRect,
            Paint()..filterQuality = FilterQuality.medium,
          );
        } else {
          canvas.drawOval(maskRect, fillPaint);
        }
    }

    canvas.restore();
    canvas.restore(); // maskPaint layer
    canvas.restore(); // content layer
  }
}
