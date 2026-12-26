import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:typemotion/domain/models/effect_item.dart';

class EffectsRenderer {
  EffectsRenderer._();

  /// Wraps [drawLayer] with all enabled [effects] so preview and export
  /// execute the exact same deterministic effect pipeline.
  static void paintWithEffects({
    required Canvas canvas,
    required Rect bounds,
    required List<EffectItem> effects,
    required double timeSec,
    required double refScale,
    required void Function(Canvas canvas) drawLayer,
  }) {
    final active = effects.where((e) => e.enabled).toList();
    if (active.isEmpty) {
      drawLayer(canvas);
      return;
    }

    // Build nested pipeline around drawLayer
    void Function(Canvas c) current = drawLayer;

    for (final fx in active) {
      final prev = current;
      final phase = fx.animated ? timeSec * fx.speed : 0.0;

      switch (fx.type) {
        case EffectType.gaussianBlur:
          final sigma = (fx.radius * fx.intensity * refScale).clamp(0.0, 48.0);
          current = (c) {
            if (sigma <= 0.15) {
              prev(c);
              return;
            }
            c.saveLayer(
              bounds.inflate(sigma * 3 + 24),
              Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            );
            prev(c);
            c.restore();
          };

        case EffectType.dropShadow:
          final blur = (fx.radius * 0.6 * refScale).clamp(0.0, 40.0);
          final rad = fx.angleDeg * math.pi / 180.0;
          final dist = 14.0 * fx.intensity * refScale;
          final dx = math.cos(rad) * dist;
          final dy = math.sin(rad) * dist;
          current = (c) {
            c.save();
            c.translate(dx, dy);
            c.saveLayer(
              bounds.inflate(blur * 3 + 24),
              Paint()
                ..colorFilter = ColorFilter.mode(
                  Color(fx.colorValue).withValues(alpha: fx.blendAmount),
                  BlendMode.srcIn,
                )
                ..imageFilter = blur > 0.2
                    ? ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur)
                    : null,
            );
            prev(c);
            c.restore();
            c.restore();
            prev(c);
          };

        case EffectType.glow:
          final sigma = (fx.radius * fx.intensity * refScale).clamp(1.0, 48.0);
          final pulse = fx.animated
              ? (0.75 + 0.25 * math.sin(phase * 3.5))
              : 1.0;
          current = (c) {
            c.saveLayer(
              bounds.inflate(sigma * 3 + 24),
              Paint()
                ..blendMode = BlendMode.plus
                ..colorFilter = ColorFilter.mode(
                  Color(fx.colorValue)
                      .withValues(alpha: (fx.blendAmount * pulse).clamp(0.0, 1.0)),
                  BlendMode.srcIn,
                )
                ..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            );
            prev(c);
            c.restore();
            prev(c);
          };

        case EffectType.colorOverlay:
          current = (c) {
            c.saveLayer(bounds.inflate(24), Paint());
            prev(c);
            c.drawRect(
              bounds.inflate(24),
              Paint()
                ..blendMode = BlendMode.srcATop
                ..color = Color(fx.colorValue).withValues(alpha: fx.blendAmount),
            );
            c.restore();
          };

        case EffectType.gradientOverlay:
          current = (c) {
            final rad = (fx.angleDeg + phase * 60.0) * math.pi / 180.0;
            final dx = math.cos(rad);
            final dy = math.sin(rad);
            c.saveLayer(bounds.inflate(24), Paint());
            prev(c);
            c.drawRect(
              bounds.inflate(24),
              Paint()
                ..blendMode = BlendMode.srcATop
                ..shader = ui.Gradient.linear(
                  Offset(
                    bounds.center.dx - bounds.width * 0.5 * dx,
                    bounds.center.dy - bounds.height * 0.5 * dy,
                  ),
                  Offset(
                    bounds.center.dx + bounds.width * 0.5 * dx,
                    bounds.center.dy + bounds.height * 0.5 * dy,
                  ),
                  [
                    Color(fx.colorValue).withValues(alpha: fx.blendAmount),
                    Color(fx.secondaryColorValue)
                        .withValues(alpha: fx.blendAmount),
                  ],
                ),
            );
            c.restore();
          };

        case EffectType.colorAdjust:
          final contrast = 0.6 + fx.intensity * 0.65;
          final t = (1.0 - contrast) * 128.0;
          final matrix = <double>[
            contrast, 0, 0, 0, t,
            0, contrast, 0, 0, t,
            0, 0, contrast, 0, t,
            0, 0, 0, 1, 0,
          ];
          current = (c) {
            c.saveLayer(
              bounds.inflate(24),
              Paint()..colorFilter = ColorFilter.matrix(matrix),
            );
            prev(c);
            c.restore();
          };

        case EffectType.rgbSplit:
        case EffectType.chromaticAberration:
          final shift = (fx.radius * 0.45 * fx.intensity * refScale)
              .clamp(1.0, 28.0);
          final rad = (fx.angleDeg + phase * 40.0) * math.pi / 180.0;
          final ox = math.cos(rad) * shift;
          final oy = math.sin(rad) * shift;
          current = (c) {
            // Cyan offset
            c.save();
            c.translate(-ox, -oy);
            c.saveLayer(
              bounds.inflate(32),
              Paint()
                ..colorFilter = ColorFilter.mode(
                  const Color(0xFF38BDF8).withValues(alpha: 0.7),
                  BlendMode.srcIn,
                ),
            );
            prev(c);
            c.restore();
            c.restore();

            // Magenta/Red offset
            c.save();
            c.translate(ox, oy);
            c.saveLayer(
              bounds.inflate(32),
              Paint()
                ..blendMode = BlendMode.plus
                ..colorFilter = ColorFilter.mode(
                  const Color(0xFFF43F5E).withValues(alpha: 0.7),
                  BlendMode.srcIn,
                ),
            );
            prev(c);
            c.restore();
            c.restore();

            prev(c);
          };

        case EffectType.glitch:
          final seed = fx.animated ? (phase * 24.0).floor() : 7;
          final sliceCount = 5;
          final maxShift = 18.0 * fx.intensity * refScale;
          current = (c) {
            final full = bounds.inflate(32);
            final sliceH = full.height / sliceCount;
            for (int i = 0; i < sliceCount; i++) {
              final hash = math.sin((seed + i * 17) * 12.9898);
              final dx = hash.abs() > 0.45 ? hash * maxShift : 0.0;
              final sliceRect = Rect.fromLTWH(
                full.left - maxShift,
                full.top + i * sliceH,
                full.width + maxShift * 2,
                sliceH + 1.0,
              );
              c.save();
              c.clipRect(sliceRect);
              c.translate(dx, 0);
              prev(c);
              c.restore();
            }
          };

        case EffectType.motionTrail:
          final rad = fx.angleDeg * math.pi / 180.0;
          final step = 10.0 * fx.intensity * refScale;
          current = (c) {
            for (int i = 3; i >= 1; i--) {
              c.save();
              c.translate(-math.cos(rad) * step * i, -math.sin(rad) * step * i);
              c.saveLayer(
                bounds.inflate(32),
                Paint()
                  ..color = Color.fromRGBO(255, 255, 255, (0.36 / i)),
              );
              prev(c);
              c.restore();
              c.restore();
            }
            prev(c);
          };

        case EffectType.lightStreaks:
          final rad = fx.angleDeg * math.pi / 180.0;
          final sigmaX = (fx.radius * 1.4 * fx.intensity * refScale)
              .clamp(2.0, 48.0);
          current = (c) {
            c.save();
            c.rotate(rad);
            c.saveLayer(
              bounds.inflate(sigmaX * 2 + 40),
              Paint()
                ..blendMode = BlendMode.plus
                ..colorFilter = ColorFilter.mode(
                  Color(fx.colorValue).withValues(alpha: fx.blendAmount * 0.75),
                  BlendMode.srcIn,
                )
                ..imageFilter =
                    ui.ImageFilter.blur(sigmaX: sigmaX, sigmaY: 1.5 * refScale),
            );
            c.rotate(-rad);
            prev(c);
            c.restore();
            c.restore();
            prev(c);
          };

        case EffectType.pixelation:
          final factor = (1.0 - (fx.intensity * 0.42)).clamp(0.15, 0.9);
          current = (c) {
            c.saveLayer(
              bounds.inflate(16),
              Paint()
                ..imageFilter = ui.ImageFilter.matrix(
                  Matrix4.diagonal3Values(factor, factor, 1.0).storage,
                  filterQuality: FilterQuality.none,
                ),
            );
            c.scale(1.0 / factor, 1.0 / factor);
            prev(c);
            c.restore();
          };

        case EffectType.liquidDistortion:
          final strips = 10;
          final amp = 10.0 * fx.intensity * refScale;
          current = (c) {
            final full = bounds.inflate(24);
            final h = full.height / strips;
            for (int i = 0; i < strips; i++) {
              final wave = math.sin(i * 0.8 + phase * 5.0) * amp;
              final rect = Rect.fromLTWH(
                full.left - amp,
                full.top + i * h,
                full.width + amp * 2,
                h + 1.0,
              );
              c.save();
              c.clipRect(rect);
              c.translate(wave, 0);
              prev(c);
              c.restore();
            }
          };

        case EffectType.noise:
          current = (c) {
            c.saveLayer(bounds.inflate(16), Paint());
            prev(c);
            final dotPaint = Paint()
              ..blendMode = BlendMode.srcATop
              ..color = Colors.white.withValues(alpha: fx.blendAmount * 0.25);
            final step = (6.0 * refScale).clamp(3.0, 12.0);
            final seedOffset = fx.animated ? (phase * 30).floor() : 1;
            int idx = 0;
            for (double y = bounds.top; y < bounds.bottom; y += step * 2) {
              for (double x = bounds.left; x < bounds.right; x += step * 2) {
                idx++;
                final v = math.sin((idx + seedOffset) * 78.233);
                if (v > 0.35) {
                  c.drawRect(Rect.fromLTWH(x, y, step * 0.7, step * 0.7), dotPaint);
                }
              }
            }
            c.restore();
          };

        case EffectType.vignette:
          current = (c) {
            prev(c);
            final vignetteRect = bounds.inflate(12);
            c.drawRect(
              vignetteRect,
              Paint()
                ..shader = ui.Gradient.radial(
                  vignetteRect.center,
                  math.max(vignetteRect.width, vignetteRect.height) * 0.65,
                  [
                    Colors.transparent,
                    Color(fx.colorValue).withValues(alpha: fx.blendAmount),
                  ],
                ),
            );
          };
      }
    }

    current(canvas);
  }
}
