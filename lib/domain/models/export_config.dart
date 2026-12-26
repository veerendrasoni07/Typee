enum ExportFormat {
  mp4('MP4 Video', 'mp4', 'H.264 video for Reels, Shorts & Feeds'),
  gif('Animated GIF', 'gif', 'Looping animated GIF for web & chat'),
  png('Still PNG', 'png', 'High-resolution single frame snapshot');

  final String label;
  final String extension;
  final String description;
  const ExportFormat(this.label, this.extension, this.description);
}

enum ExportResolution {
  p720('720p HD', 720),
  p1080('1080p Full HD', 1080);

  final String label;
  final int shortSidePx;
  const ExportResolution(this.label, this.shortSidePx);
}

enum ExportQuality {
  standard('Standard', 0.65),
  high('High', 0.85),
  ultra('Studio Max', 1.0);

  final String label;
  final double factor;
  const ExportQuality(this.label, this.factor);
}

class ExportConfig {
  final ExportFormat format;
  final ExportResolution resolution;
  final ExportQuality quality;
  final int fps;
  final double stillTimestampSec;
  final bool transparentBackground;

  const ExportConfig({
    this.format = ExportFormat.mp4,
    this.resolution = ExportResolution.p1080,
    this.quality = ExportQuality.high,
    this.fps = 30,
    this.stillTimestampSec = 1.5,
    this.transparentBackground = false,
  });

  /// Computes even output dimensions matching the project aspect ratio.
  (int width, int height) computeTargetDimensions(int srcW, int srcH) {
    if (format == ExportFormat.gif) {
      // Bound GIF dimensions so file size & encoding time stay fast on mobile.
      final maxShort = resolution == ExportResolution.p1080 ? 540 : 420;
      return _scaleShortSideEven(srcW, srcH, maxShort);
    }
    return _scaleShortSideEven(srcW, srcH, resolution.shortSidePx);
  }

  static (int, int) _scaleShortSideEven(int srcW, int srcH, int targetShort) {
    final shortSide = srcW < srcH ? srcW : srcH;
    final scale = targetShort / shortSide;
    int w = ((srcW * scale) / 2).round() * 2;
    int h = ((srcH * scale) / 2).round() * 2;
    w = w.clamp(120, 1920);
    h = h.clamp(120, 1920);
    return (w, h);
  }

  String? validate(int srcW, int srcH, double durationSec) {
    if (srcW <= 0 || srcH <= 0) {
      return 'Invalid canvas dimensions.';
    }
    if (durationSec <= 0.1 && format != ExportFormat.png) {
      return 'Composition duration is too short.';
    }
    final (w, h) = computeTargetDimensions(srcW, srcH);
    if (w % 2 != 0 || h % 2 != 0) {
      return 'Export dimensions must be even.';
    }
    return null;
  }

  double estimateSizeMb(int srcW, int srcH, double durationSec) {
    final (w, h) = computeTargetDimensions(srcW, srcH);
    if (format == ExportFormat.png) {
      return (w * h * 0.45) / (1024 * 1024);
    }
    if (format == ExportFormat.gif) {
      final gifFps = fps.clamp(12, 20);
      final frames = (durationSec * gifFps).round();
      return (frames * w * h * 0.08) / (1024 * 1024);
    }
    final bitrateMbps =
        (resolution == ExportResolution.p1080 ? 8.0 : 4.5) * quality.factor;
    return (bitrateMbps * durationSec) / 8.0;
  }

  ExportConfig copyWith({
    ExportFormat? format,
    ExportResolution? resolution,
    ExportQuality? quality,
    int? fps,
    double? stillTimestampSec,
    bool? transparentBackground,
  }) {
    return ExportConfig(
      format: format ?? this.format,
      resolution: resolution ?? this.resolution,
      quality: quality ?? this.quality,
      fps: fps ?? this.fps,
      stillTimestampSec: stillTimestampSec ?? this.stillTimestampSec,
      transparentBackground:
          transparentBackground ?? this.transparentBackground,
    );
  }
}
