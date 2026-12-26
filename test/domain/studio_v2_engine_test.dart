import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/engine/easing_functions.dart';
import 'package:typemotion/domain/engine/keyframe_evaluator.dart';
import 'package:typemotion/domain/engine/layer_evaluator.dart';
import 'package:typemotion/domain/engine/motion_path_evaluator.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/effect_item.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/domain/models/mask_config.dart';
import 'package:typemotion/domain/models/motion_path.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 2: Keyframes, Custom Bezier, Motion Paths & Hierarchy', () {
    test('KeyframeEvaluator interpolates linear, step hold, and custom Bezier',
        () {
      const track = PropertyTrack(
        property: AnimatableProperty.x,
        keyframes: [
          Keyframe(
            id: 'k1',
            timeSec: 0.0,
            value: 0.2,
            easing: EasingType.linear,
          ),
          Keyframe(
            id: 'k2',
            timeSec: 1.0,
            value: 0.8,
            easing: EasingType.customBezier,
            bezier: CubicBezierPoints(x1: 0.0, y1: 0.0, x2: 1.0, y2: 1.0),
          ),
          Keyframe(
            id: 'k3',
            timeSec: 2.0,
            value: 0.4,
            hold: true,
          ),
          Keyframe(
            id: 'k4',
            timeSec: 3.0,
            value: 0.9,
          ),
        ],
      );

      expect(KeyframeEvaluator.evaluateTrack(track, 0.0), closeTo(0.2, 0.001));
      expect(KeyframeEvaluator.evaluateTrack(track, 0.5), closeTo(0.5, 0.001));
      expect(KeyframeEvaluator.evaluateTrack(track, 1.5), closeTo(0.6, 0.01));
      // Hold segment stays at 0.4 until k4
      expect(KeyframeEvaluator.evaluateTrack(track, 2.5), closeTo(0.4, 0.001));
      expect(KeyframeEvaluator.evaluateTrack(track, 3.0), closeTo(0.9, 0.001));
    });

    test('PlaybackLoopMode handles loop, pingPong, and reverse', () {
      expect(
        KeyframeEvaluator.mapLocalTime(
          compositionTimeSec: 2.5,
          startTimeSec: 0.0,
          endTimeSec: 2.0,
          mode: PlaybackLoopMode.loop,
        ),
        closeTo(0.5, 0.001),
      );
      expect(
        KeyframeEvaluator.mapLocalTime(
          compositionTimeSec: 2.5,
          startTimeSec: 0.0,
          endTimeSec: 2.0,
          mode: PlaybackLoopMode.pingPong,
        ),
        closeTo(1.5, 0.001),
      );
      expect(
        KeyframeEvaluator.mapLocalTime(
          compositionTimeSec: 0.5,
          startTimeSec: 0.0,
          endTimeSec: 2.0,
          mode: PlaybackLoopMode.reverse,
        ),
        closeTo(1.5, 0.001),
      );
    });

    test('MotionPathEvaluator computes curved coordinates and tangent angle',
        () {
      const path = MotionPathConfig(
        enabled: true,
        startTimeSec: 0.0,
        endTimeSec: 2.0,
        easing: EasingType.linear,
        orientToPath: true,
        points: [
          MotionPathPoint(x: 0.1, y: 0.5, handleOutDx: 0.2, handleOutDy: -0.3),
          MotionPathPoint(x: 0.9, y: 0.5, handleInDx: -0.2, handleInDy: -0.3),
        ],
      );

      final start = MotionPathEvaluator.evaluate(path, 0.0)!;
      final mid = MotionPathEvaluator.evaluate(path, 1.0)!;
      final end = MotionPathEvaluator.evaluate(path, 2.0)!;

      expect(start.x, closeTo(0.1, 0.01));
      expect(mid.x, closeTo(0.5, 0.05));
      expect(mid.y, lessThan(0.5)); // arched upward
      expect(end.x, closeTo(0.9, 0.01));
    });

    test('LayerEvaluator resolves Group parent-child hierarchy & cycle guard',
        () {
      const group = CompositionLayer(
        id: 'grp_1',
        name: 'Group',
        type: LayerType.group,
        x: 0.7,
        y: 0.4,
        scaleX: 1.5,
        scaleY: 1.5,
        opacity: 0.8,
        endTimeSec: 4.0,
        animation: AnimationConfig(entranceId: 'fade_in', exitId: 'none'),
      );
      const child = CompositionLayer(
        id: 'child_1',
        name: 'Child',
        type: LayerType.shape,
        parentId: 'grp_1',
        x: 0.5,
        y: 0.5,
        opacity: 0.5,
        endTimeSec: 4.0,
        animation: AnimationConfig(entranceId: 'fade_in', exitId: 'none'),
        shapeData: ShapeLayerData(),
      );

      final byId = {'grp_1': group, 'child_1': child};
      final eval = LayerEvaluator.evaluateWithHierarchy(
        child,
        byId,
        const TimingConfig(),
        2.0,
      );

      expect(eval.activeInTime, isTrue);
      expect(eval.x, closeTo(0.7, 0.001));
      expect(eval.y, closeTo(0.4, 0.001));
      expect(eval.scaleX, closeTo(1.5, 0.001));
      expect(eval.opacity, closeTo(0.4, 0.001));

      // Cycle guard check
      final cyclicA = group.copyWith(parentId: 'child_1');
      final cyclicEval = LayerEvaluator.evaluateWithHierarchy(
        cyclicA,
        {'grp_1': cyclicA, 'child_1': child},
        const TimingConfig(),
        2.0,
      );
      expect(cyclicEval.activeInTime, isTrue);
    });

    test('Spring physics solver settles at 1.0', () {
      expect(EasingFunctions.evaluateSpring(0.0), 0.0);
      expect(EasingFunctions.evaluateSpring(1.0), 1.0);
      expect(
        EasingFunctions.evaluateSpring(0.35, stiffness: 260, damping: 10),
        greaterThan(0.5),
      );
    });
  });

  group('Phase 3: SVG Validation', () {
    test('accepts clean SVG and rejects script/event/external URIs', () {
      const valid =
          '<svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="40" fill="#fff"/></svg>';
      expect(SvgValidator.validateAndSanitize(valid).valid, isTrue);

      const withScript =
          '<svg viewBox="0 0 100 100"><script>alert(1)</script></svg>';
      expect(SvgValidator.validateAndSanitize(withScript).valid, isFalse);

      const withOnClick =
          '<svg viewBox="0 0 100 100"><rect onclick="evil()" width="10" height="10"/></svg>';
      expect(SvgValidator.validateAndSanitize(withOnClick).valid, isFalse);

      const withRemoteUrl =
          '<svg viewBox="0 0 100 100"><image href="https://evil.test/x.png"/></svg>';
      expect(SvgValidator.validateAndSanitize(withRemoteUrl).valid, isFalse);
    });
  });

  group('Phase 4 & 5: Multi-layer, Effects, Mask & Extrusion Rendering', () {
    Future<Uint8List> render(
      Project p,
      double t, {
      bool transparent = false,
    }) async {
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, 180, 180));
      CompositionRenderer.paintFrame(
        canvas,
        const Size(180, 180),
        p,
        t,
        transparentBackground: transparent,
      );
      final pic = rec.endRecording();
      final img = await pic.toImage(180, 180);
      pic.dispose();
      final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      img.dispose();
      return bytes!.buffer.asUint8List();
    }

    test('shapes, effects, masks, and transparent background alter output',
        () async {
      final baseProject = Project(
        id: 'v2_render',
        name: 'V2 Render',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        width: 1080,
        height: 1080,
        nodes: const [
          CompositionLayer(
            id: 'shape_1',
            name: 'Star',
            type: LayerType.shape,
            width: 0.5,
            height: 0.5,
            endTimeSec: 4.0,
            shapeData: ShapeLayerData(kind: ShapeKind.star),
          ),
          CompositionLayer(
            id: 'text_1',
            name: 'Title',
            type: LayerType.text,
            endTimeSec: 4.0,
            textData: TextLayer(
              id: 'text_1',
              text: 'STUDIO',
              extrusionEnabled: true,
              extrusionDepth: 10,
              pathMode: TextPathMode.arc,
            ),
          ),
        ],
        background: const BackgroundConfig(
          type: BackgroundType.solid,
          solidColorValue: 0xFF0A0A0D,
          patternType: BackgroundPatternType.grid,
        ),
        timing: const TimingConfig(),
      );

      final withEffects = baseProject.copyWith(
        nodes: [
          baseProject.nodes.first.copyWith(
            effects: const [
              EffectItem(id: 'fx1', type: EffectType.rgbSplit, intensity: 1.5),
            ],
            mask: const MaskConfig(
              type: MaskShapeType.circle,
              width: 0.4,
              height: 0.4,
              feather: 8.0,
            ),
          ),
          baseProject.nodes.last,
        ],
      );

      final a = await render(baseProject, 1.8);
      final b = await render(withEffects, 1.8);
      final c = await render(baseProject, 1.8, transparent: true);

      expect(a, isNot(equals(b)));
      expect(a, isNot(equals(c)));
    });
  });
}
