import 'package:shared_preferences/shared_preferences.dart';
import 'package:typemotion/domain/models/app_settings.dart';
import 'package:typemotion/domain/models/export_config.dart';

class SettingsRepository {
  static const _kResolution = 'tm_default_resolution';
  static const _kFps = 'tm_default_fps';
  static const _kAspect = 'tm_default_aspect';
  static const _kQuality = 'tm_default_quality';
  static const _kHaptics = 'tm_haptics_enabled';
  static const _kSafeArea = 'tm_safe_area_default';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final resName = prefs.getString(_kResolution);
    final res = ExportResolution.values.firstWhere(
      (e) => e.name == resName,
      orElse: () => ExportResolution.p1080,
    );
    final qualName = prefs.getString(_kQuality);
    final qual = ExportQuality.values.firstWhere(
      (e) => e.name == qualName,
      orElse: () => ExportQuality.high,
    );
    return AppSettings(
      defaultResolution: res,
      defaultFps: prefs.getInt(_kFps) ?? 30,
      defaultAspectPresetId: prefs.getString(_kAspect) ?? 'story',
      defaultQuality: qual,
      hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      showSafeAreaDefault: prefs.getBool(_kSafeArea) ?? false,
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kResolution, settings.defaultResolution.name);
    await prefs.setInt(_kFps, settings.defaultFps);
    await prefs.setString(_kAspect, settings.defaultAspectPresetId);
    await prefs.setString(_kQuality, settings.defaultQuality.name);
    await prefs.setBool(_kHaptics, settings.hapticsEnabled);
    await prefs.setBool(_kSafeArea, settings.showSafeAreaDefault);
  }
}
