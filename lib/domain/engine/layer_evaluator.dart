import 'dart:math' as math;

import 'package:typemotion/domain/engine/animation_engine.dart';
import 'package:typemotion/domain/engine/easing_functions.dart';
import 'package:typemotion/domain/engine/keyframe_evaluator.dart';
import 'package:typemotion/domain/engine/motion_path_evaluator.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/domain/models/timing_config.dart';

class EvaluatedLayerState {
  final bool activeInTime;
  final double localTimeSec;
  final double x;
  final double y;
  final double scaleX;
  final double scaleY;
  final double rotationRad;
  final double opacity;
  final int? overrideFillColor;
  final int? overrideStrokeColor;
  final double? overrideStrokeWidth;
  final double extraBlur;
  final double? overrideShadowBlur;
  final double extraLetterSpacing;
  final double? overrideMaskProgress;
  final double? overrideExtrusionDepth;
  final double gradientShift;
  final FrameTransformState presetFrame;

  const EvaluatedLayerState({
    required this.activeInTime,
    required this.localTimeSec,
    required this.x,
    required this.y,
    required this.scaleX,
    required this.scaleY,
    required this.rotationRad,
    required this.opacity,
    this.overrideFillColor,
    this.overrideStrokeColor,
    this.overrideStrokeWidth,
    this.extraBlur = 0.0,
    this.overrideShadowBlur,
    this.extraLetterSpacing = 0.0,
    this.overrideMaskProgress,
    this.overrideExtrusionDepth,
    this.gradientShift = 0.0,
    required this.presetFrame,
  });
}

class LayerEvaluator {
  LayerEvaluator._();

  /// Evaluates a single layer's local properties at composition [timeSec],
  /// combining timeline trim, playback mode, preset animation, keyframes,
  /// spring physics, and motion path.
  static EvaluatedLayerState evaluateLocal(
    CompositionLayer layer,
    TimingConfig projectTiming,
    double timeSec,
  ) {
    if (!layer.visible) {
      return const EvaluatedLayerState(
        activeInTime: false,
        localTimeSec: 0.0,
        x: 0.5,
        y: 0.5,
        scaleX: 1.0,
        scaleY: 1.0,
        rotationRad: 0.0,
        opacity: 0.0,
        presetFrame: FrameTransformState(opacity: 0.0),
      );
    }

    final start = layer.startTimeSec;
    final end = math.max(start + 0.05, layer.endTimeSec);
    if (timeSec < start || timeSec > end) {
      return const EvaluatedLayerState(
        activeInTime: false,
        localTimeSec: 0.0,
        x: 0.5,
        y: 0.5,
        scaleX: 1.0,
        scaleY: 1.0,
        rotationRad: 0.0,
        opacity: 0.0,
        presetFrame: FrameTransformState(opacity: 0.0),
      );
    }

    final localTime = KeyframeEvaluator.mapLocalTime(
      compositionTimeSec: timeSec,
      startTimeSec: start,
      endTimeSec: end,
      mode: layer.playbackMode,
    );

    final layerDuration = (end - start).clamp(0.1, 60.0);
    final layerTiming = TimingConfig(
      totalDurationSec: layerDuration,
      entranceDurationSec: layer.entranceDurationSec.clamp(0.0, layerDuration),
      exitDurationSec: layer.exitDurationSec.clamp(0.0, layerDuration),
      delaySec: layer.delaySec.clamp(0.0, layerDuration * 0.5),
      fps: projectTiming.fps,
    ).normalized();

    var presetFrame = AnimationEngine.evaluateFrame(
      layer.animation,
      layerTiming,
      localTime,
    );

    // Optional spring settle modulation during entrance
    if (layer.spring.enabled && layerTiming.entranceDurationSec > 0.01) {
      final entT = ((localTime - layerTiming.delaySec) /
              layerTiming.entranceDurationSec)
          .clamp(0.0, 1.0);
      final springVal = EasingFunctions.evaluateSpring(
        entT,
        stiffness: layer.spring.stiffness,
        damping: layer.spring.damping,
      );
      final extraScale = 1.0 + (springVal - entT) * 0.35;
      presetFrame = FrameTransformState(
        opacity: presetFrame.opacity,
        offsetX: presetFrame.offsetX,
        offsetY: presetFrame.offsetY,
        scale: (presetFrame.scale * extraScale).clamp(0.05, 4.0),
        rotationRad: presetFrame.rotationRad,
        blurSigma: presetFrame.blurSigma,
        letterSpacingDelta: presetFrame.letterSpacingDelta,
        maskProgress: presetFrame.maskProgress,
        maskDirection: presetFrame.maskDirection,
        gradientSweep: presetFrame.gradientSweep,
        glitchAmount: presetFrame.glitchAmount,
        showTypewriterCursor: presetFrame.showTypewriterCursor,
        unitMode: presetFrame.unitMode,
        entranceRaw: presetFrame.entranceRaw,
        entranceEased: springVal.clamp(0.0, 1.3),
        exitRaw: presetFrame.exitRaw,
        exitEased: presetFrame.exitEased,
        continuousPhase: presetFrame.continuousPhase,
      );
    }

    // Evaluate explicit keyframe tracks
    final kfValues = KeyframeEvaluator.evaluateAll(layer.tracks, localTime);

    double x = kfValues[AnimatableProperty.x] ?? layer.x;
    double y = kfValues[AnimatableProperty.y] ?? layer.y;
    final scaleX =
        (kfValues[AnimatableProperty.scaleX] ?? layer.scaleX) * presetFrame.scale;
    final scaleY =
        (kfValues[AnimatableProperty.scaleY] ?? layer.scaleY) * presetFrame.scale;
    double rotRad =
        ((kfValues[AnimatableProperty.rotationDeg] ?? layer.rotationDeg) *
                math.pi /
                180.0) +
            presetFrame.rotationRad;
    final opacity =
        ((kfValues[AnimatableProperty.opacity] ?? layer.opacity) *
                presetFrame.opacity)
            .clamp(0.0, 1.0);

    // Motion path overrides/drives position and optional tangent rotation
    final pathSample = MotionPathEvaluator.evaluate(layer.motionPath, localTime);
    if (pathSample != null) {
      x = pathSample.x;
      y = pathSample.y;
      if (layer.motionPath!.orientToPath) {
        rotRad += pathSample.angleRad;
      }
    }

    return EvaluatedLayerState(
      activeInTime: true,
      localTimeSec: localTime,
      x: x,
      y: y,
      scaleX: scaleX,
      scaleY: scaleY,
      rotationRad: rotRad,
      opacity: opacity,
      overrideFillColor: kfValues[AnimatableProperty.fillColor]?.round(),
      overrideStrokeColor: kfValues[AnimatableProperty.strokeColor]?.round(),
      overrideStrokeWidth: kfValues[AnimatableProperty.strokeWidth],
      extraBlur:
          (kfValues[AnimatableProperty.blur] ?? 0.0) + presetFrame.blurSigma,
      overrideShadowBlur: kfValues[AnimatableProperty.shadowBlur],
      extraLetterSpacing:
          (kfValues[AnimatableProperty.letterSpacing] ?? 0.0) +
              presetFrame.letterSpacingDelta,
      overrideMaskProgress: kfValues[AnimatableProperty.maskProgress],
      overrideExtrusionDepth: kfValues[AnimatableProperty.extrusionDepth],
      gradientShift: kfValues[AnimatableProperty.gradientShift] ?? 0.0,
      presetFrame: presetFrame,
    );
  }

  /// Resolves hierarchical parent transforms (e.g. GroupLayer -> Child).
  static EvaluatedLayerState evaluateWithHierarchy(
    CompositionLayer layer,
    Map<String, CompositionLayer> byId,
    TimingConfig projectTiming,
    double timeSec, {
    Set<String>? visited,
  }) {
    final local = evaluateLocal(layer, projectTiming, timeSec);
    if (!local.activeInTime || layer.parentId == null) return local;

    final seen = visited ?? <String>{layer.id};
    if (seen.contains(layer.parentId)) return local; // cycle guard
    final parent = byId[layer.parentId];
    if (parent == null) return local;

    seen.add(parent.id);
    final parentEval = evaluateWithHierarchy(
      parent,
      byId,
      projectTiming,
      timeSec,
      visited: seen,
    );

    if (!parentEval.activeInTime) {
      return EvaluatedLayerState(
        activeInTime: false,
        localTimeSec: local.localTimeSec,
        x: local.x,
        y: local.y,
        scaleX: local.scaleX,
        scaleY: local.scaleY,
        rotationRad: local.rotationRad,
        opacity: 0.0,
        presetFrame: local.presetFrame,
      );
    }

    // Transform child offset relative to parent center (0.5, 0.5 baseline)
    final dx = local.x - 0.5;
    final dy = local.y - 0.5;
    final cosR = math.cos(parentEval.rotationRad);
    final sinR = math.sin(parentEval.rotationRad);
    final sx = dx * parentEval.scaleX;
    final sy = dy * parentEval.scaleY;
    final rx = sx * cosR - sy * sinR;
    final ry = sx * sinR + sy * cosR;

    return EvaluatedLayerState(
      activeInTime: true,
      localTimeSec: local.localTimeSec,
      x: parentEval.x + rx,
      y: parentEval.y + ry,
      scaleX: local.scaleX * parentEval.scaleX,
      scaleY: local.scaleY * parentEval.scaleY,
      rotationRad: local.rotationRad + parentEval.rotationRad,
      opacity: (local.opacity * parentEval.opacity).clamp(0.0, 1.0),
      overrideFillColor: local.overrideFillColor,
      overrideStrokeColor: local.overrideStrokeColor,
      overrideStrokeWidth: local.overrideStrokeWidth,
      extraBlur: local.extraBlur + parentEval.extraBlur,
      overrideShadowBlur: local.overrideShadowBlur,
      extraLetterSpacing: local.extraLetterSpacing,
      overrideMaskProgress: local.overrideMaskProgress,
      overrideExtrusionDepth: local.overrideExtrusionDepth,
      gradientShift: local.gradientShift,
      presetFrame: local.presetFrame,
    );
  }
}
