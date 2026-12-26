class AppConstants {
  AppConstants._();

  static const String appName = 'TypeMotion';
  static const String appVersion = '1.0.0';
  static const int currentProjectSchemaVersion = 1;
  static const int maxUndoHistory = 40;
  static const int autosaveDebounceMs = 900;

  static const List<int> supportedFrameRates = [24, 30, 60];
  static const double minCompositionDurationSec = 1.5;
  static const double maxCompositionDurationSec = 15.0;
  static const double defaultCompositionDurationSec = 4.0;
}
