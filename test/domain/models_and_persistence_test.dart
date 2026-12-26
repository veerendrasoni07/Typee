import 'package:flutter_test/flutter_test.dart';
import 'package:typemotion/core/constants/canvas_presets.dart';
import 'package:typemotion/domain/engine/history_stack.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

void main() {
  group('Project serialization & migration', () {
    test('roundtrip toJson -> fromJson preserves all fields', () {
      final now = DateTime(2026, 12, 26, 20, 30);
      final original = Project(
        id: 'proj_123',
        name: 'Launch Reel',
        createdAt: now,
        updatedAt: now,
        width: 1080,
        height: 1920,
        layers: const [
          TextLayer(
            id: 'l1',
            text: 'Hello\nWorld',
            fontFamily: 'PlayfairDisplay',
            fontSize: 92,
            fontWeight: 700,
            italic: true,
            letterSpacing: 1.5,
            lineHeight: 1.2,
            textAlign: TextAlignOption.left,
            colorValue: 0xFFEDE9FE,
            opacity: 0.95,
            x: 0.42,
            y: 0.55,
            rotationDeg: -5.0,
            shadowEnabled: true,
            strokeEnabled: true,
            strokeWidth: 4.0,
          ),
        ],
        animation: const AnimationConfig(
          entranceId: 'word_stagger',
          exitId: 'blur_out',
          continuousId: 'floating',
          easing: EasingType.cubic,
          intensity: 1.3,
          speed: 1.2,
          staggerIntervalSec: 0.08,
          direction: AnimationDirection.left,
        ),
        background: const BackgroundConfig(
          type: BackgroundType.radialGradient,
          gradientColors: [0xFF312E81, 0xFF09090B],
          radialCenterX: 0.4,
          radialCenterY: 0.6,
        ),
        timing: const TimingConfig(
          totalDurationSec: 5.5,
          entranceDurationSec: 1.2,
          exitDurationSec: 0.8,
          delaySec: 0.3,
          fps: 60,
        ),
        templateId: 'tpl_cinematic_title',
      );

      final json = original.toJson();
      final decoded = Project.fromJson(json);

      expect(decoded.id, original.id);
      expect(decoded.name, original.name);
      expect(decoded.width, 1080);
      expect(decoded.height, 1920);
      expect(decoded.layers.length, 1);
      expect(decoded.primaryLayer, original.primaryLayer);
      expect(decoded.animation, original.animation);
      expect(decoded.background, original.background);
      expect(decoded.timing, original.timing);
      expect(decoded.templateId, 'tpl_cinematic_title');
    });

    test('migrates v0 legacy textLayer format to v2 nodes list', () {
      final legacy = <String, dynamic>{
        'schemaVersion': 0,
        'id': 'legacy_1',
        'name': 'Old Project',
        'width': 1080,
        'height': 1080,
        'textLayer': {
          'id': 't1',
          'text': 'Migrated Text',
          'fontFamily': 'Inter',
        },
      };

      final project = Project.fromJson(legacy);
      expect(project.schemaVersion, 2);
      expect(project.layers.length, 1);
      expect(project.nodes.length, 1);
      expect(project.primaryLayer.text, 'Migrated Text');
    });

    test('recovers safely from invalid dimensions and corrupt fields', () {
      final corrupt = <String, dynamic>{
        'id': '',
        'name': '',
        'width': 99999,
        'height': -50,
        'layers': 'invalid_type',
      };

      final project = Project.fromJson(corrupt);
      expect(project.id, isNotEmpty);
      expect(project.name, 'Untitled Composition');
      expect(project.width, 1080);
      expect(project.height, 1920);
      expect(project.layers, isNotEmpty);
    });
  });

  group('TimingConfig normalization', () {
    test('clamps entrance + exit + delay within totalDurationSec', () {
      const invalid = TimingConfig(
        totalDurationSec: 2.0,
        entranceDurationSec: 1.8,
        exitDurationSec: 1.8,
        delaySec: 0.5,
        fps: 45, // unsupported fps -> defaults to 30
      );

      final normalized = invalid.normalized();
      expect(
        normalized.delaySec +
            normalized.entranceDurationSec +
            normalized.exitDurationSec,
        lessThanOrEqualTo(normalized.totalDurationSec + 0.01),
      );
      expect(normalized.holdDurationSec, greaterThanOrEqualTo(0.0));
      expect(normalized.fps, 30);
    });
  });

  group('CanvasPresets & ExportConfig validation', () {
    test('validates odd, too small, or oversized dimensions', () {
      expect(CanvasPresets.validateDimensions(1080, 1920), isNull);
      expect(CanvasPresets.validateDimensions(1081, 1080), isNotNull);
      expect(CanvasPresets.validateDimensions(200, 1080), isNotNull);
      expect(CanvasPresets.validateDimensions(2400, 1080), isNotNull);
      expect(CanvasPresets.validateDimensions(1920, 1920), isNotNull);
    });

    test('computes even export dimensions preserving aspect ratio', () {
      const cfg1080 = ExportConfig(
        format: ExportFormat.mp4,
        resolution: ExportResolution.p1080,
      );
      expect(cfg1080.computeTargetDimensions(1080, 1920), (1080, 1920));
      expect(cfg1080.computeTargetDimensions(1080, 1350), (1080, 1350));

      const cfg720 = ExportConfig(
        format: ExportFormat.mp4,
        resolution: ExportResolution.p720,
      );
      final (w720, h720) = cfg720.computeTargetDimensions(1080, 1920);
      expect(w720, 720);
      expect(h720, 1280);
      expect(w720 % 2, 0);
      expect(h720 % 2, 0);

      const cfgGif = ExportConfig(
        format: ExportFormat.gif,
        resolution: ExportResolution.p1080,
      );
      final (wg, hg) = cfgGif.computeTargetDimensions(1080, 1920);
      expect(wg, 540);
      expect(hg, 960);
    });
  });

  group('HistoryStack Undo & Redo', () {
    test('maintains order, clears redo on push, and respects maxDepth', () {
      var stack = HistoryStack.initial(0, maxDepth: 3);
      stack = stack.push(1).push(2).push(3).push(4);

      expect(stack.current, 4);
      expect(stack.undoCount, 3); // 0 evicted because maxDepth = 3

      stack = stack.undo();
      expect(stack.current, 3);
      expect(stack.canRedo, isTrue);

      stack = stack.undo();
      expect(stack.current, 2);

      stack = stack.redo();
      expect(stack.current, 3);

      // New push clears redo branch
      stack = stack.push(99);
      expect(stack.canRedo, isFalse);
      expect(stack.current, 99);
    });

    test('transient baseline commit collapses slider drags to one undo step',
        () {
      var stack = HistoryStack.initial(10);
      const baseline = 10;
      stack = stack.replaceCurrent(11).replaceCurrent(12).replaceCurrent(15);
      stack = stack.commitFromBaseline(baseline, 15);

      expect(stack.current, 15);
      expect(stack.undoCount, 1);
      stack = stack.undo();
      expect(stack.current, 10);
    });
  });
}
