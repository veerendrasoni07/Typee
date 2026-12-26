# TypeMotion v2.0

**Offline 2D Kinetic Typography & Motion Graphics Studio for Android**

TypeMotion is a production-quality, 100% offline mobile 2D motion-graphics and kinetic typography studio built with Flutter, Dart, Riverpod, SQLite, and native Android `MediaCodec` + `MediaMuxer`.

---

## Architecture

- **`lib/core/`**: Dark studio design system (`AppColors`, `AppTypography`, `AppTheme`), canvas aspect presets, 12 locally bundled OFL font families (`FontCatalog`), and haptic feedback.
- **`lib/domain/models/`**: Schema-versioned (`schemaVersion: 2`, backward-compatible with v0/v1) immutable composition models (`Project`, `CompositionLayer`, `TextLayer`, `ShapeLayerData`, `ImageLayerData`, `SvgLayerData`, `PropertyTrack`, `Keyframe`, `CubicBezierPoints`, `MotionPathConfig`, `EffectItem`, `MaskConfig`, `BackgroundConfig`, `TimingConfig`, `ExportConfig`, `ExportRecord`, `TemplateItem`, `AppSettings`).
- **`lib/domain/engine/`**:
  - `EasingFunctions`: 12 easings including Linear, Quad, Cubic, Back, Bounce, Elastic, Custom Cubic Bezier, plus damped Spring physics.
  - `KeyframeEvaluator` & `MotionPathEvaluator` & `LayerEvaluator`: Deterministic timeline evaluation, playback loop modes (`once`, `loop`, `pingPong`, `reverse`), cubic Bezier motion paths with orient-to-path, and cycle-safe `GroupLayer` parent-child transform hierarchy.
  - `SvgValidator` & `SvgPictureLoader`: Offline XML SVG sanitizer (rejecting `<script>`, `on*` event attributes, and external URIs) + `flutter_svg` `ui.Picture` compilation.
  - `ShapeRenderer`, `EffectsRenderer`, `MaskRenderer`, and `CompositionRenderer`: Unified Canvas rendering pipeline shared identically between the interactive editor preview and offscreen export.
  - `TemplateCatalog`: 16 editable templates across 7 categories (including multi-layer shape, SVG, curved path text, and extruded compositions).
- **`lib/data/`**: SQLite (`projects`, `export_history`, `user_templates`), `SharedPreferences`, and file-backed `AssetManager`.
- **`lib/platform/` & `android/.../Mp4VideoEncoder.kt`**: Hardware-accelerated H.264 MP4 export (`MediaCodec` + EGL14 ES2 + `MediaMuxer`), streaming Isolate GIF encoder, PNG/transparent PNG export, MediaExtractor/MediaMetadataRetriever validation, and Android `MediaStore` saving.
- **`lib/state/` & `lib/presentation/`**: Multi-layer Studio (`Edit`, `Layers`, `Style`, `Animate` Presets & Keyframes/Bezier/Motion Path, `Effects`, `Mask`, `Backdrop`, `Timeline`), Assets Library, Export History, User Templates, and Settings.

---

## Setup & Build Instructions

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Release APK output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Known Limitations
- **Audio**: Compositions are visual-only (`Audio disabled`); audio track mixing is not included yet.
- **GIF Bounds**: Animated GIF exports are bounded to 540px/420px short side and 12–20 FPS to keep mobile memory and file sizes practical.
- **Physical Device Validation**: On-device integration tests and release APK UI checks were executed on the Android `Medium_Phone_API_37.0` emulator (`emulator-5554`); physical OEM hardware testing is recommended before Play Store distribution.
