import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/models/composition_layer.dart';

class ShapeRenderer {
  ShapeRenderer._();

  static void paintShape(
    Canvas canvas,
    Rect bounds,
    ShapeLayerData shape,
    double refScale,
    double opacity, {
    int? overrideFillColor,
    int? overrideStrokeColor,
    double? overrideStrokeWidth,
    double? overrideShadowBlur,
    double gradientShift = 0.0,
  }) {
    if (bounds.width <= 0 || bounds.height <= 0 || opacity <= 0.002) return;

    final path = buildShapePath(bounds, shape, refScale);
    final fillColor =
        Color(overrideFillColor ?? shape.fillColorValue).withValues(
      alpha: Color(overrideFillColor ?? shape.fillColorValue).a * opacity,
    );

    // 1. Optional shadow
    if (shape.shadowEnabled) {
      final blur = (overrideShadowBlur ?? shape.shadowBlur) * refScale;
      final shadowPaint = Paint()
        ..color = Color(shape.shadowColorValue).withValues(
          alpha: Color(shape.shadowColorValue).a * opacity,
        )
        ..maskFilter =
            blur > 0.2 ? MaskFilter.blur(BlurStyle.normal, blur * 0.6) : null;
      canvas.save();
      canvas.translate(
        shape.shadowOffsetX * refScale,
        shape.shadowOffsetY * refScale,
      );
      if (shape.kind == ShapeKind.line) {
        shadowPaint
          ..style = PaintingStyle.stroke
          ..strokeWidth =
              (overrideStrokeWidth ?? shape.strokeWidth) * refScale * 2.0
          ..strokeCap = StrokeCap.round;
      }
      canvas.drawPath(path, shadowPaint);
      canvas.restore();
    }

    // 2. Fill pass (non-line shapes)
    if (shape.kind != ShapeKind.line) {
      final fillPaint = Paint()..style = PaintingStyle.fill;
      if (shape.gradientEnabled && shape.gradientColors.length >= 2) {
        final colors = shape.gradientColors
            .map((c) => Color(c).withValues(alpha: Color(c).a * opacity))
            .toList();
        final rad = (shape.gradientAngleDeg + gradientShift * 360.0) *
            math.pi /
            180.0;
        final dx = math.cos(rad);
        final dy = math.sin(rad);
        fillPaint.shader = ui.Gradient.linear(
          Offset(
            bounds.center.dx - bounds.width * 0.5 * dx,
            bounds.center.dy - bounds.height * 0.5 * dy,
          ),
          Offset(
            bounds.center.dx + bounds.width * 0.5 * dx,
            bounds.center.dy + bounds.height * 0.5 * dy,
          ),
          colors,
          List.generate(colors.length, (i) => i / (colors.length - 1)),
        );
      } else {
        fillPaint.color = fillColor;
      }
      canvas.drawPath(path, fillPaint);
    }

    // 3. Stroke pass (always drawn for line; optional for other shapes)
    if (shape.kind == ShapeKind.line ||
        (shape.strokeEnabled &&
            (overrideStrokeWidth ?? shape.strokeWidth) > 0.1)) {
      final strokeColor = shape.kind == ShapeKind.line && !shape.strokeEnabled
          ? fillColor
          : Color(overrideStrokeColor ?? shape.strokeColorValue).withValues(
              alpha: Color(overrideStrokeColor ?? shape.strokeColorValue).a *
                  opacity,
            );
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = strokeColor
        ..strokeWidth =
            (overrideStrokeWidth ?? shape.strokeWidth) * refScale * 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, strokePaint);
    }
  }

  static Path buildShapePath(
    Rect bounds,
    ShapeLayerData shape,
    double refScale,
  ) {
    final path = Path();
    switch (shape.kind) {
      case ShapeKind.rectangle:
        path.addRect(bounds);
      case ShapeKind.roundedRect:
        final r = math.min(
          shape.cornerRadius * refScale,
          math.min(bounds.width, bounds.height) * 0.5,
        );
        path.addRRect(RRect.fromRectAndRadius(bounds, Radius.circular(r)));
      case ShapeKind.circle:
        final diameter = math.min(bounds.width, bounds.height);
        path.addOval(
          Rect.fromCenter(
            center: bounds.center,
            width: diameter,
            height: diameter,
          ),
        );
      case ShapeKind.ellipse:
        path.addOval(bounds);
      case ShapeKind.triangle:
        path.moveTo(bounds.center.dx, bounds.top);
        path.lineTo(bounds.right, bounds.bottom);
        path.lineTo(bounds.left, bounds.bottom);
        path.close();
      case ShapeKind.polygon:
        final sides = shape.sides.clamp(3, 12);
        final rx = bounds.width * 0.5;
        final ry = bounds.height * 0.5;
        for (int i = 0; i < sides; i++) {
          final angle = -math.pi * 0.5 + (2.0 * math.pi * i / sides);
          final px = bounds.center.dx + rx * math.cos(angle);
          final py = bounds.center.dy + ry * math.sin(angle);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
      case ShapeKind.star:
        final points = shape.sides.clamp(3, 12);
        final rx = bounds.width * 0.5;
        final ry = bounds.height * 0.5;
        final inner = shape.innerRadiusRatio.clamp(0.15, 0.9);
        for (int i = 0; i < points * 2; i++) {
          final angle = -math.pi * 0.5 + (math.pi * i / points);
          final ratio = i.isEven ? 1.0 : inner;
          final px = bounds.center.dx + rx * ratio * math.cos(angle);
          final py = bounds.center.dy + ry * ratio * math.sin(angle);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
      case ShapeKind.line:
        path.moveTo(bounds.left, bounds.center.dy);
        path.lineTo(bounds.right, bounds.center.dy);
      case ShapeKind.arrow:
        final shaftH = bounds.height * 0.34;
        final headX = bounds.left + bounds.width * 0.6;
        path.moveTo(bounds.left, bounds.center.dy - shaftH * 0.5);
        path.lineTo(headX, bounds.center.dy - shaftH * 0.5);
        path.lineTo(headX, bounds.top);
        path.lineTo(bounds.right, bounds.center.dy);
        path.lineTo(headX, bounds.bottom);
        path.lineTo(headX, bounds.center.dy + shaftH * 0.5);
        path.lineTo(bounds.left, bounds.center.dy + shaftH * 0.5);
        path.close();
      case ShapeKind.customPath:
        final pts = shape.customPoints;
        if (pts.isNotEmpty) {
          path.moveTo(
            bounds.left + pts.first.x * bounds.width,
            bounds.top + pts.first.y * bounds.height,
          );
          for (int i = 1; i < pts.length; i++) {
            path.lineTo(
              bounds.left + pts[i].x * bounds.width,
              bounds.top + pts[i].y * bounds.height,
            );
          }
          path.close();
        }
    }
    return path;
  }
}
