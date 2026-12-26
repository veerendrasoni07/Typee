import 'package:typemotion/core/constants/app_constants.dart';

class TimingConfig {
  final double totalDurationSec;
  final double entranceDurationSec;
  final double exitDurationSec;
  final double delaySec;
  final int fps;

  const TimingConfig({
    this.totalDurationSec = 4.0,
    this.entranceDurationSec = 0.9,
    this.exitDurationSec = 0.65,
    this.delaySec = 0.0,
    this.fps = 30,
  });

  double get holdDurationSec {
    final hold =
        totalDurationSec - delaySec - entranceDurationSec - exitDurationSec;
    return hold < 0 ? 0.0 : hold;
  }

  int get totalFrames => (totalDurationSec * fps).round().clamp(1, 3600);

  /// Ensures delay + entrance + exit never exceeds totalDurationSec.
  TimingConfig normalized() {
    final clampedFps = AppConstants.supportedFrameRates.contains(fps) ? fps : 30;
    final total = totalDurationSec.clamp(
      AppConstants.minCompositionDurationSec,
      AppConstants.maxCompositionDurationSec,
    );
    final delay = delaySec.clamp(0.0, total * 0.4);
    final available = (total - delay).clamp(0.4, total);

    double ent = entranceDurationSec.clamp(0.2, available);
    double ext = exitDurationSec.clamp(0.0, available);

    if (ent + ext > available) {
      final ratio = available / (ent + ext);
      ent = double.parse((ent * ratio).toStringAsFixed(2));
      ext = double.parse((ext * ratio).toStringAsFixed(2));
    }

    return TimingConfig(
      totalDurationSec: double.parse(total.toStringAsFixed(2)),
      entranceDurationSec: double.parse(ent.toStringAsFixed(2)),
      exitDurationSec: double.parse(ext.toStringAsFixed(2)),
      delaySec: double.parse(delay.toStringAsFixed(2)),
      fps: clampedFps,
    );
  }

  TimingConfig copyWith({
    double? totalDurationSec,
    double? entranceDurationSec,
    double? exitDurationSec,
    double? delaySec,
    int? fps,
  }) {
    return TimingConfig(
      totalDurationSec: totalDurationSec ?? this.totalDurationSec,
      entranceDurationSec: entranceDurationSec ?? this.entranceDurationSec,
      exitDurationSec: exitDurationSec ?? this.exitDurationSec,
      delaySec: delaySec ?? this.delaySec,
      fps: fps ?? this.fps,
    ).normalized();
  }

  Map<String, dynamic> toJson() => {
        'totalDurationSec': totalDurationSec,
        'entranceDurationSec': entranceDurationSec,
        'exitDurationSec': exitDurationSec,
        'delaySec': delaySec,
        'fps': fps,
      };

  factory TimingConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TimingConfig();
    return TimingConfig(
      totalDurationSec:
          (json['totalDurationSec'] as num?)?.toDouble() ?? 4.0,
      entranceDurationSec:
          (json['entranceDurationSec'] as num?)?.toDouble() ?? 0.9,
      exitDurationSec:
          (json['exitDurationSec'] as num?)?.toDouble() ?? 0.65,
      delaySec: (json['delaySec'] as num?)?.toDouble() ?? 0.0,
      fps: (json['fps'] as num?)?.toInt() ?? 30,
    ).normalized();
  }

  @override
  bool operator ==(Object other) {
    return other is TimingConfig &&
        other.totalDurationSec == totalDurationSec &&
        other.entranceDurationSec == entranceDurationSec &&
        other.exitDurationSec == exitDurationSec &&
        other.delaySec == delaySec &&
        other.fps == fps;
  }

  @override
  int get hashCode => Object.hash(
        totalDurationSec,
        entranceDurationSec,
        exitDurationSec,
        delaySec,
        fps,
      );
}
