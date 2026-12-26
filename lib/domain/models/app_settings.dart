import 'package:typemotion/domain/models/export_config.dart';

class AppSettings {
  final ExportResolution defaultResolution;
  final int defaultFps;
  final String defaultAspectPresetId;
  final ExportQuality defaultQuality;
  final bool hapticsEnabled;
  final bool showSafeAreaDefault;

  const AppSettings({
    this.defaultResolution = ExportResolution.p1080,
    this.defaultFps = 30,
    this.defaultAspectPresetId = 'story',
    this.defaultQuality = ExportQuality.high,
    this.hapticsEnabled = true,
    this.showSafeAreaDefault = false,
  });

  AppSettings copyWith({
    ExportResolution? defaultResolution,
    int? defaultFps,
    String? defaultAspectPresetId,
    ExportQuality? defaultQuality,
    bool? hapticsEnabled,
    bool? showSafeAreaDefault,
  }) {
    return AppSettings(
      defaultResolution: defaultResolution ?? this.defaultResolution,
      defaultFps: defaultFps ?? this.defaultFps,
      defaultAspectPresetId:
          defaultAspectPresetId ?? this.defaultAspectPresetId,
      defaultQuality: defaultQuality ?? this.defaultQuality,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      showSafeAreaDefault: showSafeAreaDefault ?? this.showSafeAreaDefault,
    );
  }
}
