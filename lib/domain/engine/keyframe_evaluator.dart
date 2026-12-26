import 'package:flutter/material.dart';
import 'package:typemotion/domain/engine/easing_functions.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/keyframe.dart';

class KeyframeEvaluator {
  KeyframeEvaluator._();

  /// Maps composition time into a layer's local timeline respecting
  /// [startTimeSec], [endTimeSec], and [PlaybackLoopMode].
  static double mapLocalTime({
    required double compositionTimeSec,
    required double startTimeSec,
    required double endTimeSec,
    required PlaybackLoopMode mode,
  }) {
    final span = (endTimeSec - startTimeSec).clamp(0.05, 60.0);
    final rawLocal = (compositionTimeSec - startTimeSec).clamp(0.0, span);

    switch (mode) {
      case PlaybackLoopMode.once:
        return rawLocal;
      case PlaybackLoopMode.reverse:
        return span - rawLocal;
      case PlaybackLoopMode.loop:
        // Loop at 1x cycle over span (or modulo when span > 0)
        final elapsed = (compositionTimeSec - startTimeSec).clamp(0.0, 600.0);
        return elapsed % span;
      case PlaybackLoopMode.pingPong:
        final elapsed = (compositionTimeSec - startTimeSec).clamp(0.0, 600.0);
        final cycle = (elapsed / span).floor();
        final phase = elapsed % span;
        return cycle.isEven ? phase : (span - phase);
    }
  }

  /// Evaluates a single [PropertyTrack] at [localTimeSec].
  static double? evaluateTrack(PropertyTrack track, double localTimeSec) {
    final kfs = track.sortedKeyframes;
    if (kfs.isEmpty) return null;
    if (kfs.length == 1) return kfs.first.value;
    if (localTimeSec <= kfs.first.timeSec) return kfs.first.value;
    if (localTimeSec >= kfs.last.timeSec) return kfs.last.value;

    for (int i = 0; i < kfs.length - 1; i++) {
      final a = kfs[i];
      final b = kfs[i + 1];
      if (localTimeSec >= a.timeSec && localTimeSec <= b.timeSec) {
        if (a.hold) return a.value;
        final dt = b.timeSec - a.timeSec;
        if (dt <= 0.0001) return b.value;
        final rawT = ((localTimeSec - a.timeSec) / dt).clamp(0.0, 1.0);
        final eased = EasingFunctions.evaluate(
          a.easing,
          rawT,
          bezier: a.bezier,
        );

        if (track.property.isColor) {
          final c1 = Color(a.value.round());
          final c2 = Color(b.value.round());
          final lerped = Color.lerp(c1, c2, eased.clamp(0.0, 1.0)) ?? c1;
          return lerped.toARGB32().toDouble();
        }
        return a.value + (b.value - a.value) * eased;
      }
    }
    return kfs.last.value;
  }

  /// Evaluates all tracks on a layer into a lookup map.
  static Map<AnimatableProperty, double> evaluateAll(
    List<PropertyTrack> tracks,
    double localTimeSec,
  ) {
    final result = <AnimatableProperty, double>{};
    for (final track in tracks) {
      final v = evaluateTrack(track, localTimeSec);
      if (v != null) {
        result[track.property] = v;
      }
    }
    return result;
  }
}
