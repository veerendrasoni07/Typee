import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typemotion/domain/engine/animation_engine.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/engine/easing_functions.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EasingFunctions', () {
    test('all easings start at 0.0 and finish at 1.0', () {
      for (final easing in EasingType.values) {
        expect(
          EasingFunctions.evaluate(easing, 0.0),
          closeTo(0.0, 0.001),
          reason: '${easing.name} at t=0',
        );
        expect(
          EasingFunctions.evaluate(easing, 1.0),
          closeTo(1.0, 0.001),
          reason: '${easing.name} at t=1',
        );
      }
    });
  });

  group('AnimationEngine determinism & phases', () {
    const timing = TimingConfig(
      totalDurationSec: 4.0,
      entranceDurationSec: 1.0,
      exitDurationSec: 1.0,
      delaySec: 0.2,
    );

    test('produces identical transform for identical inputs', () {
      const cfg = AnimationConfig(
        entranceId: 'slide_up',
        exitId: 'fade_out',
        continuousId: 'floating',
        easing: EasingType.cubic,
      );

      final a = AnimationEngine.evaluateFrame(cfg, timing, 1.35);
      final b = AnimationEngine.evaluateFrame(cfg, timing, 1.35);

      expect(a.opacity, b.opacity);
      expect(a.offsetX, b.offsetX);
      expect(a.offsetY, b.offsetY);
      expect(a.scale, b.scale);
      expect(a.rotationRad, b.rotationRad);
    });

    test('respects delay, entrance, hold, and exit opacity progression', () {
      const cfg = AnimationConfig(
        entranceId: 'fade_in',
        exitId: 'fade_out',
      );

      final beforeDelay = AnimationEngine.evaluateFrame(cfg, timing, 0.1);
      expect(beforeDelay.opacity, 0.0);

      final midEntrance = AnimationEngine.evaluateFrame(cfg, timing, 0.7);
      expect(midEntrance.opacity, greaterThan(0.0));
      expect(midEntrance.opacity, lessThan(1.0));

      final hold = AnimationEngine.evaluateFrame(cfg, timing, 2.0);
      expect(hold.opacity, closeTo(1.0, 0.001));

      final endExit = AnimationEngine.evaluateFrame(cfg, timing, 4.0);
      expect(endExit.opacity, closeTo(0.0, 0.001));
    });

    test('per-character stagger activates characters progressively', () {
      const cfg = AnimationConfig(
        entranceId: 'typewriter',
        exitId: 'none',
        staggerIntervalSec: 0.05,
      );
      final frameMid = AnimationEngine.evaluateFrame(cfg, timing, 0.7);
      final first = AnimationEngine.evaluateUnit(cfg, frameMid, 0, 10);
      final last = AnimationEngine.evaluateUnit(cfg, frameMid, 9, 10);

      expect(first.visible, isTrue);
      expect(last.visible, isFalse);
    });
  });

  group('CompositionRenderer frame generation', () {
    Future<Uint8List> renderToRgba(Project project, double timeSec) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 180, 320));
      CompositionRenderer.paintFrame(
        canvas,
        const Size(180, 320),
        project,
        timeSec,
      );
      final picture = recorder.endRecording();
      final img = await picture.toImage(180, 320);
      picture.dispose();
      final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      return bytes!.buffer.asUint8List();
    }

    test('renders deterministic RGBA frames and animates across timestamps',
        () async {
      final project = Project(
        id: 'render_test',
        name: 'Render Test',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        width: 1080,
        height: 1920,
        layers: const [
          TextLayer(
            id: 'l1',
            text: 'KINETIC',
            fontFamily: 'Inter',
            fontSize: 110,
            colorValue: 0xFFFFFFFF,
          ),
        ],
        animation: const AnimationConfig(
          entranceId: 'fade_in',
          exitId: 'fade_out',
        ),
        background: const BackgroundConfig(
          type: BackgroundType.solid,
          solidColorValue: 0xFF0A0A0D,
        ),
        timing: const TimingConfig(
          totalDurationSec: 3.0,
          entranceDurationSec: 1.0,
          exitDurationSec: 0.5,
        ),
      );

      final frameStart = await renderToRgba(project, 0.0);
      final frameHoldA = await renderToRgba(project, 1.5);
      final frameHoldB = await renderToRgba(project, 1.5);

      expect(frameHoldA.length, 180 * 320 * 4);
      // Determinism: identical timestamp produces identical bytes
      expect(frameHoldA, equals(frameHoldB));
      // Animation progress: start (invisible text) differs from hold (visible text)
      expect(frameStart, isNot(equals(frameHoldA)));
    });

    test('handles empty text and missing background image safely', () async {
      final edgeProject = Project(
        id: 'edge_test',
        name: 'Edge',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        width: 1080,
        height: 1080,
        layers: const [TextLayer(id: 'l1', text: '')],
        animation: const AnimationConfig(entranceId: 'char_stagger'),
        background: const BackgroundConfig(
          type: BackgroundType.image,
          imagePath: '/nonexistent/path/missing.png',
        ),
        timing: const TimingConfig(),
      );

      final bytes = await renderToRgba(edgeProject, 1.0);
      expect(bytes.length, 180 * 320 * 4);
    });
  });
}
