import 'dart:math' as math;

import 'package:typemotion/domain/engine/easing_functions.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/timing_config.dart';

class AnimationPresetRegistry {
  AnimationPresetRegistry._();

  static const List<AnimationPresetMeta> entrancePresets = [
    AnimationPresetMeta(
      id: 'fade_in',
      name: 'Fade In',
      category: AnimationCategory.entrance,
      description: 'Clean editorial opacity reveal',
      supportsIntensity: false,
    ),
    AnimationPresetMeta(
      id: 'slide_up',
      name: 'Slide Up',
      category: AnimationCategory.entrance,
      description: 'Smooth upward glide into place',
      supportsDirection: true,
    ),
    AnimationPresetMeta(
      id: 'slide_down',
      name: 'Slide Down',
      category: AnimationCategory.entrance,
      description: 'Descend cleanly from above',
    ),
    AnimationPresetMeta(
      id: 'slide_left',
      name: 'Slide Left',
      category: AnimationCategory.entrance,
      description: 'Enter briskly from the right edge',
    ),
    AnimationPresetMeta(
      id: 'slide_right',
      name: 'Slide Right',
      category: AnimationCategory.entrance,
      description: 'Enter briskly from the left edge',
    ),
    AnimationPresetMeta(
      id: 'zoom_in',
      name: 'Zoom In',
      category: AnimationCategory.entrance,
      description: 'Scale up from focal point',
    ),
    AnimationPresetMeta(
      id: 'zoom_out',
      name: 'Zoom Out',
      category: AnimationCategory.entrance,
      description: 'Settle down from bold scale',
    ),
    AnimationPresetMeta(
      id: 'pop_in',
      name: 'Pop In',
      category: AnimationCategory.entrance,
      description: 'Crisp kinetic overshoot snap',
    ),
    AnimationPresetMeta(
      id: 'rotate_in',
      name: 'Rotate In',
      category: AnimationCategory.entrance,
      description: 'Tilted arc sweep into alignment',
    ),
    AnimationPresetMeta(
      id: 'blur_reveal',
      name: 'Blur Reveal',
      category: AnimationCategory.entrance,
      description: 'Cinematic focus pull from soft blur',
    ),
    AnimationPresetMeta(
      id: 'typewriter',
      name: 'Typewriter',
      category: AnimationCategory.entrance,
      description: 'Sequential keystroke character reveal',
      supportsStagger: true,
      supportsIntensity: false,
    ),
    AnimationPresetMeta(
      id: 'word_reveal',
      name: 'Word Reveal',
      category: AnimationCategory.entrance,
      description: 'Crisp word-by-word kinetic appearance',
      supportsStagger: true,
    ),
    AnimationPresetMeta(
      id: 'char_reveal',
      name: 'Char Reveal',
      category: AnimationCategory.entrance,
      description: 'Sequential character-by-character pop',
      supportsStagger: true,
    ),
  ];

  static const List<AnimationPresetMeta> advancedPresets = [
    AnimationPresetMeta(
      id: 'char_stagger',
      name: 'Char Stagger',
      category: AnimationCategory.advanced,
      description: 'Cascading per-character kinetic rise',
      supportsStagger: true,
    ),
    AnimationPresetMeta(
      id: 'word_stagger',
      name: 'Word Stagger',
      category: AnimationCategory.advanced,
      description: 'Rhythmic per-word editorial cascade',
      supportsStagger: true,
    ),
    AnimationPresetMeta(
      id: 'tracking_reveal',
      name: 'Tracking Reveal',
      category: AnimationCategory.advanced,
      description: 'Letter spacing condenses to target',
    ),
    AnimationPresetMeta(
      id: 'mask_reveal',
      name: 'Mask Reveal',
      category: AnimationCategory.advanced,
      description: 'Directional geometric wipe reveal',
      supportsDirection: true,
    ),
    AnimationPresetMeta(
      id: 'gradient_reveal',
      name: 'Gradient Sweep',
      category: AnimationCategory.advanced,
      description: 'Luminous highlight sweep across glyphs',
    ),
    AnimationPresetMeta(
      id: 'glitch_reveal',
      name: 'Glitch Reveal',
      category: AnimationCategory.advanced,
      description: 'Deterministic RGB chromatic slice settle',
    ),
  ];

  static const List<AnimationPresetMeta> exitPresets = [
    AnimationPresetMeta(
      id: 'none',
      name: 'None',
      category: AnimationCategory.exit,
      description: 'Stay visible until end',
      supportsIntensity: false,
    ),
    AnimationPresetMeta(
      id: 'fade_out',
      name: 'Fade Out',
      category: AnimationCategory.exit,
      description: 'Dissolve smoothly to transparent',
      supportsIntensity: false,
    ),
    AnimationPresetMeta(
      id: 'slide_out',
      name: 'Slide Out',
      category: AnimationCategory.exit,
      description: 'Glide out in chosen direction',
      supportsDirection: true,
    ),
    AnimationPresetMeta(
      id: 'zoom_out_exit',
      name: 'Zoom Out',
      category: AnimationCategory.exit,
      description: 'Shrink away to center',
    ),
    AnimationPresetMeta(
      id: 'rotate_out',
      name: 'Rotate Out',
      category: AnimationCategory.exit,
      description: 'Spin and fade out cleanly',
    ),
    AnimationPresetMeta(
      id: 'blur_out',
      name: 'Blur Out',
      category: AnimationCategory.exit,
      description: 'Defocus into soft Gaussian mist',
    ),
    AnimationPresetMeta(
      id: 'word_exit',
      name: 'Word Exit',
      category: AnimationCategory.exit,
      description: 'Dismiss word-by-word in sequence',
      supportsStagger: true,
    ),
  ];

  static const List<AnimationPresetMeta> continuousPresets = [
    AnimationPresetMeta(
      id: 'none',
      name: 'None',
      category: AnimationCategory.continuous,
      description: 'Static hold between entrance and exit',
      supportsIntensity: false,
    ),
    AnimationPresetMeta(
      id: 'floating',
      name: 'Floating',
      category: AnimationCategory.continuous,
      description: 'Weightless vertical drift',
      supportsSpeed: true,
    ),
    AnimationPresetMeta(
      id: 'breathing',
      name: 'Breathing',
      category: AnimationCategory.continuous,
      description: 'Organic gentle scale rhythm',
      supportsSpeed: true,
    ),
    AnimationPresetMeta(
      id: 'pulse',
      name: 'Pulse',
      category: AnimationCategory.continuous,
      description: 'Heartbeat scale and brightness accent',
      supportsSpeed: true,
    ),
    AnimationPresetMeta(
      id: 'gentle_rotation',
      name: 'Gentle Tilt',
      category: AnimationCategory.continuous,
      description: 'Subtle pendulum tilt oscillation',
      supportsSpeed: true,
    ),
    AnimationPresetMeta(
      id: 'bounce',
      name: 'Bounce',
      category: AnimationCategory.continuous,
      description: 'Playful buoyant hop cycle',
      supportsSpeed: true,
    ),
    AnimationPresetMeta(
      id: 'wave',
      name: 'Wave',
      category: AnimationCategory.continuous,
      description: 'Per-character undulating sine wave',
      supportsSpeed: true,
    ),
    AnimationPresetMeta(
      id: 'flicker',
      name: 'Flicker',
      category: AnimationCategory.continuous,
      description: 'Atmospheric neon light pulse',
      supportsSpeed: true,
    ),
  ];

  static List<AnimationPresetMeta> get allEntranceAndAdvanced => [
        ...entrancePresets,
        ...advancedPresets,
      ];

  static List<AnimationPresetMeta> get all => [
        ...entrancePresets,
        ...advancedPresets,
        ...exitPresets,
        ...continuousPresets,
      ];

  static AnimationPresetMeta findById(String id) {
    for (final preset in all) {
      if (preset.id == id) return preset;
    }
    return entrancePresets.first;
  }
}

enum UnitSplitMode { none, character, word }

class FrameTransformState {
  final double opacity;
  final double offsetX; // Normalized fraction of canvas short side
  final double offsetY; // Normalized fraction of canvas short side
  final double scale;
  final double rotationRad;
  final double blurSigma;
  final double letterSpacingDelta;
  final double maskProgress; // 0..1 when masking
  final AnimationDirection maskDirection;
  final double gradientSweep; // -1..2 when gradient_reveal is active
  final double glitchAmount; // 0..1
  final bool showTypewriterCursor;
  final UnitSplitMode unitMode;
  final double entranceRaw; // 0..1
  final double entranceEased; // 0..1
  final double exitRaw; // 0..1
  final double exitEased; // 0..1
  final double continuousPhase; // radians / seconds * speed

  const FrameTransformState({
    this.opacity = 1.0,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.scale = 1.0,
    this.rotationRad = 0.0,
    this.blurSigma = 0.0,
    this.letterSpacingDelta = 0.0,
    this.maskProgress = 1.0,
    this.maskDirection = AnimationDirection.up,
    this.gradientSweep = -1.0,
    this.glitchAmount = 0.0,
    this.showTypewriterCursor = false,
    this.unitMode = UnitSplitMode.none,
    this.entranceRaw = 1.0,
    this.entranceEased = 1.0,
    this.exitRaw = 0.0,
    this.exitEased = 0.0,
    this.continuousPhase = 0.0,
  });
}

class UnitTransform {
  final double opacity;
  final double offsetX;
  final double offsetY;
  final double scale;
  final double rotationRad;
  final bool visible;

  const UnitTransform({
    this.opacity = 1.0,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.scale = 1.0,
    this.rotationRad = 0.0,
    this.visible = true,
  });
}

class AnimationEngine {
  AnimationEngine._();

  static FrameTransformState evaluateFrame(
    AnimationConfig config,
    TimingConfig timing,
    double timeSec,
  ) {
    final t = timeSec.clamp(0.0, timing.totalDurationSec);

    // 1. Entrance progress [0..1]
    double entranceRaw;
    if (t < timing.delaySec) {
      entranceRaw = 0.0;
    } else if (timing.entranceDurationSec <= 0.001) {
      entranceRaw = 1.0;
    } else {
      entranceRaw =
          ((t - timing.delaySec) / timing.entranceDurationSec).clamp(0.0, 1.0);
    }
    final entranceEased = EasingFunctions.evaluate(config.easing, entranceRaw);

    // 2. Exit progress [0..1] (0 = fully visible, 1 = exited)
    final exitStart =
        (timing.totalDurationSec - timing.exitDurationSec).clamp(0.0, timing.totalDurationSec);
    double exitRaw = 0.0;
    if (config.exitId != 'none' &&
        timing.exitDurationSec > 0.001 &&
        t > exitStart) {
      exitRaw = ((t - exitStart) / timing.exitDurationSec).clamp(0.0, 1.0);
    }
    final exitEased = EasingFunctions.evaluate(config.easing, exitRaw);

    final intensity = config.intensity;
    final continuousTime =
        math.max(0.0, t - timing.delaySec) * config.speed;

    double opacity = 1.0;
    double offsetX = 0.0;
    double offsetY = 0.0;
    double scale = 1.0;
    double rotationRad = 0.0;
    double blurSigma = 0.0;
    double letterSpacingDelta = 0.0;
    double maskProgress = 1.0;
    double gradientSweep = -1.0;
    double glitchAmount = 0.0;
    bool showCursor = false;
    UnitSplitMode unitMode = UnitSplitMode.none;

    // 3. Apply Entrance / Advanced preset
    final invEnt = 1.0 - entranceEased;
    switch (config.entranceId) {
      case 'fade_in':
        opacity *= entranceEased;
      case 'slide_up':
        opacity *= entranceEased.clamp(0.0, 1.0);
        offsetY += invEnt * 0.14 * intensity;
      case 'slide_down':
        opacity *= entranceEased.clamp(0.0, 1.0);
        offsetY -= invEnt * 0.14 * intensity;
      case 'slide_left':
        opacity *= entranceEased.clamp(0.0, 1.0);
        offsetX += invEnt * 0.18 * intensity;
      case 'slide_right':
        opacity *= entranceEased.clamp(0.0, 1.0);
        offsetX -= invEnt * 0.18 * intensity;
      case 'zoom_in':
        opacity *= entranceEased.clamp(0.0, 1.0);
        scale *= (1.0 - 0.45 * intensity) + (0.45 * intensity * entranceEased);
      case 'zoom_out':
        opacity *= entranceEased.clamp(0.0, 1.0);
        scale *= 1.0 + (0.55 * intensity * invEnt);
      case 'pop_in':
        opacity *= (entranceRaw * 2.5).clamp(0.0, 1.0);
        final popCurve = _popOvershoot(entranceRaw, intensity);
        scale *= popCurve;
      case 'rotate_in':
        opacity *= entranceEased.clamp(0.0, 1.0);
        rotationRad += invEnt * (0.28 * intensity);
        scale *= 0.82 + 0.18 * entranceEased;
      case 'blur_reveal':
        opacity *= entranceEased.clamp(0.0, 1.0);
        blurSigma += invEnt * 18.0 * intensity;
      case 'typewriter':
        unitMode = UnitSplitMode.character;
        if (entranceRaw < 1.0 && entranceRaw > 0.0) {
          showCursor = ((t * 4.0).floor() % 2 == 0);
        }
      case 'char_reveal':
      case 'char_stagger':
        unitMode = UnitSplitMode.character;
      case 'word_reveal':
      case 'word_stagger':
        unitMode = UnitSplitMode.word;
      case 'tracking_reveal':
        opacity *= entranceEased.clamp(0.0, 1.0);
        letterSpacingDelta += invEnt * 24.0 * intensity;
      case 'mask_reveal':
        maskProgress = entranceEased.clamp(0.0, 1.0);
      case 'gradient_reveal':
        opacity *= (entranceRaw * 4.0).clamp(0.0, 1.0);
        gradientSweep = entranceRaw < 1.0 ? (-0.3 + entranceEased * 1.6) : -1.0;
      case 'glitch_reveal':
        opacity *= (entranceRaw * 5.0).clamp(0.0, 1.0);
        if (entranceRaw < 0.92) {
          glitchAmount = (1.0 - entranceRaw / 0.92) * intensity;
        }
      default:
        opacity *= entranceEased.clamp(0.0, 1.0);
    }

    // 4. Apply Continuous preset (dampened smoothly during exit)
    final continuousWeight = 1.0 - exitEased;
    if (continuousWeight > 0.001 && entranceRaw > 0.1) {
      final entryBlend = (entranceRaw * 1.5).clamp(0.0, 1.0) * continuousWeight;
      switch (config.continuousId) {
        case 'floating':
          offsetY +=
              math.sin(continuousTime * 2.4) * 0.022 * intensity * entryBlend;
        case 'breathing':
          scale *= 1.0 +
              math.sin(continuousTime * 2.0) * 0.045 * intensity * entryBlend;
        case 'pulse':
          final beat = math.pow(
            (math.sin(continuousTime * 3.4) + 1.0) * 0.5,
            2,
          );
          scale *= 1.0 + beat * 0.075 * intensity * entryBlend;
          opacity *= 1.0 - (1.0 - beat) * 0.15 * entryBlend;
        case 'gentle_rotation':
          rotationRad +=
              math.sin(continuousTime * 1.8) * 0.055 * intensity * entryBlend;
        case 'bounce':
          final hop = math.sin(continuousTime * 3.6).abs();
          offsetY -= hop * 0.032 * intensity * entryBlend;
        case 'wave':
          if (unitMode == UnitSplitMode.none) {
            unitMode = UnitSplitMode.character;
          }
        case 'flicker':
          final deterministicPulse = (math.sin(continuousTime * 19.0) *
                      math.cos(continuousTime * 7.3) +
                  1.0) *
              0.5;
          if (deterministicPulse < 0.18) {
            opacity *= 0.45 + 0.55 * (1.0 - 0.5 * intensity).clamp(0.2, 1.0);
          }
        case 'none':
        default:
          break;
      }
    }

    // 5. Apply Exit preset
    if (exitEased > 0.0001) {
      switch (config.exitId) {
        case 'fade_out':
          opacity *= (1.0 - exitEased);
        case 'slide_out':
          opacity *= (1.0 - exitEased);
          switch (config.direction) {
            case AnimationDirection.up:
              offsetY -= exitEased * 0.16 * intensity;
            case AnimationDirection.down:
              offsetY += exitEased * 0.16 * intensity;
            case AnimationDirection.left:
              offsetX -= exitEased * 0.2 * intensity;
            case AnimationDirection.right:
              offsetX += exitEased * 0.2 * intensity;
          }
        case 'zoom_out_exit':
          opacity *= (1.0 - exitEased);
          scale *= (1.0 - 0.45 * intensity * exitEased).clamp(0.2, 1.5);
        case 'rotate_out':
          opacity *= (1.0 - exitEased);
          rotationRad -= exitEased * 0.3 * intensity;
          scale *= (1.0 - 0.2 * exitEased);
        case 'blur_out':
          opacity *= (1.0 - exitEased);
          blurSigma += exitEased * 18.0 * intensity;
        case 'word_exit':
          unitMode = UnitSplitMode.word;
        case 'none':
        default:
          break;
      }
    }

    return FrameTransformState(
      opacity: opacity.clamp(0.0, 1.0),
      offsetX: offsetX,
      offsetY: offsetY,
      scale: scale.clamp(0.05, 4.0),
      rotationRad: rotationRad,
      blurSigma: blurSigma.clamp(0.0, 32.0),
      letterSpacingDelta: letterSpacingDelta,
      maskProgress: maskProgress,
      maskDirection: config.direction,
      gradientSweep: gradientSweep,
      glitchAmount: glitchAmount,
      showTypewriterCursor: showCursor,
      unitMode: unitMode,
      entranceRaw: entranceRaw,
      entranceEased: entranceEased,
      exitRaw: exitRaw,
      exitEased: exitEased,
      continuousPhase: continuousTime,
    );
  }

  static double _popOvershoot(double t, double intensity) {
    if (t <= 0.0) return 0.01;
    if (t >= 1.0) return 1.0;
    final overshoot = 0.18 * intensity;
    if (t < 0.7) {
      final p = EasingFunctions.evaluate(EasingType.easeOut, t / 0.7);
      return 0.35 + (0.65 + overshoot) * p;
    } else {
      final p = EasingFunctions.evaluate(EasingType.easeInOut, (t - 0.7) / 0.3);
      return (1.0 + overshoot) - overshoot * p;
    }
  }

  /// Evaluates per-character or per-word transform deterministically.
  static UnitTransform evaluateUnit(
    AnimationConfig config,
    FrameTransformState frame,
    int index,
    int totalCount,
  ) {
    if (totalCount <= 0) return const UnitTransform();

    double opacity = frame.opacity;
    double offsetX = 0.0;
    double offsetY = 0.0;
    double scale = 1.0;
    double rotationRad = 0.0;
    bool visible = true;

    // Stagger normalized window
    final spread = (totalCount > 1)
        ? (config.staggerIntervalSec * totalCount).clamp(0.25, 0.78)
        : 0.0;
    final unitWindow = (1.0 - spread).clamp(0.18, 1.0);
    final startFrac =
        totalCount > 1 ? (index / (totalCount - 1)) * spread : 0.0;

    final localEntRaw =
        ((frame.entranceRaw - startFrac) / unitWindow).clamp(0.0, 1.0);
    final localEnt = EasingFunctions.evaluate(config.easing, localEntRaw);

    switch (config.entranceId) {
      case 'typewriter':
        final threshold = (index + 1) / totalCount;
        visible = frame.entranceRaw >= (threshold - (1.0 / (totalCount * 1.4)));
        if (!visible) opacity = 0.0;
      case 'char_reveal':
      case 'word_reveal':
        opacity *= localEnt;
        scale *= 0.72 + 0.28 * localEnt;
      case 'char_stagger':
        opacity *= localEnt;
        offsetY += (1.0 - localEnt) * 0.055 * config.intensity;
        rotationRad += (1.0 - localEnt) * 0.08 * config.intensity;
      case 'word_stagger':
        opacity *= localEnt;
        offsetY += (1.0 - localEnt) * 0.07 * config.intensity;
      default:
        break;
    }

    // Continuous Wave
    if (config.continuousId == 'wave' && frame.entranceRaw > 0.1) {
      final contWeight =
          (frame.entranceRaw * 1.5).clamp(0.0, 1.0) * (1.0 - frame.exitEased);
      offsetY += math.sin(frame.continuousPhase * 3.8 - index * 0.55) *
          0.022 *
          config.intensity *
          contWeight;
    }

    // Word Exit
    if (config.exitId == 'word_exit' && frame.exitRaw > 0.0) {
      final exitSpread = (totalCount > 1) ? 0.55 : 0.0;
      final exitWin = (1.0 - exitSpread).clamp(0.2, 1.0);
      final exitStart =
          totalCount > 1 ? (index / (totalCount - 1)) * exitSpread : 0.0;
      final localExit = EasingFunctions.evaluate(
        config.easing,
        ((frame.exitRaw - exitStart) / exitWin).clamp(0.0, 1.0),
      );
      opacity *= (1.0 - localExit);
      offsetY -= localExit * 0.04 * config.intensity;
    }

    return UnitTransform(
      opacity: opacity.clamp(0.0, 1.0),
      offsetX: offsetX,
      offsetY: offsetY,
      scale: scale.clamp(0.05, 3.0),
      rotationRad: rotationRad,
      visible: visible && opacity > 0.005,
    );
  }
}
