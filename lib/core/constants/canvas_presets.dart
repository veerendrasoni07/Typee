class CanvasPreset {
  final String id;
  final String name;
  final String subtitle;
  final int width;
  final int height;
  final String aspectLabel;

  const CanvasPreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.width,
    required this.height,
    required this.aspectLabel,
  });

  double get aspectRatio => width / height;
}

class CanvasPresets {
  CanvasPresets._();

  static const int minDimension = 360;
  static const int maxDimension = 1920;
  static const int maxPixelCount = 1920 * 1080;

  static const CanvasPreset square = CanvasPreset(
    id: 'square',
    name: 'Square',
    subtitle: 'Instagram Post',
    width: 1080,
    height: 1080,
    aspectLabel: '1:1',
  );

  static const CanvasPreset portrait = CanvasPreset(
    id: 'portrait',
    name: 'Portrait',
    subtitle: 'Feed Post',
    width: 1080,
    height: 1350,
    aspectLabel: '4:5',
  );

  static const CanvasPreset story = CanvasPreset(
    id: 'story',
    name: 'Story / Reel',
    subtitle: 'Reels, Shorts & TikTok',
    width: 1080,
    height: 1920,
    aspectLabel: '9:16',
  );

  static const CanvasPreset landscape = CanvasPreset(
    id: 'landscape',
    name: 'Landscape',
    subtitle: 'YouTube & Widescreen',
    width: 1920,
    height: 1080,
    aspectLabel: '16:9',
  );

  static const List<CanvasPreset> all = [
    story,
    square,
    portrait,
    landscape,
  ];

  static CanvasPreset? findByDimensions(int width, int height) {
    for (final preset in all) {
      if (preset.width == width && preset.height == height) {
        return preset;
      }
    }
    return null;
  }

  /// Validates custom dimensions against memory and codec bounds.
  static String? validateDimensions(int width, int height) {
    if (width < minDimension || height < minDimension) {
      return 'Dimensions must be at least ${minDimension}px on each side.';
    }
    if (width > maxDimension || height > maxDimension) {
      return 'Dimensions cannot exceed ${maxDimension}px for reliable offline export.';
    }
    if (width % 2 != 0 || height % 2 != 0) {
      return 'Width and height must be even numbers for H.264 video encoding.';
    }
    if (width * height > maxPixelCount) {
      return 'Total pixel area exceeds 1080p budget ($maxPixelCount px).';
    }
    return null;
  }
}
