# TypeMotion

**Offline Kinetic Typography & Motion Design Studio for Android**

TypeMotion is a production-quality, 100% offline mobile motion-graphics studio built with Flutter, Dart, Riverpod, SQLite, and native Android `MediaCodec` + `MediaMuxer`.

---

## Architecture

TypeMotion follows a strict layered separation:

- **`lib/core/`**: Studio dark theme (`AppColors`, `AppTypography`, `AppTheme`), canvas aspect presets, locally bundled OFL font catalog (`FontCatalog`), and haptic helpers.
- **`lib/domain/models/`**: Immutable, schema-versioned domain models (`Project`, `TextLayer`, `AnimationConfig`, `BackgroundConfig`, `TimingConfig`, `ExportConfig`, `ExportRecord`, `TemplateItem`, `AppSettings`).
- **`lib/domain/engine/`**:
  - `EasingFunctions`: Linear, Ease In, Ease Out, Ease In Out, Cubic, Bounce, Elastic.
  - `AnimationEngine`: Deterministic timestamp-based evaluator covering 30+ presets across Entrance, Advanced Typography, Continuous, and Exit categories.
  - `CompositionRenderer`: Shared `Canvas` renderer used identically by both the live interactive preview and the offscreen export rasterizer (`ui.PictureRecorder`).
  - `HistoryStack`: Bounded undo/redo stack with transient gesture coalescing.
  - `TemplateCatalog`: 14 original editable templates across 7 categories.
- **`lib/data/`**: Local SQLite persistence (`sqflite`), `SharedPreferences` settings, and scoped file-backed asset management (`AssetManager`).
- **`lib/platform/` & `android/.../Mp4VideoEncoder.kt`**:
  - Hardware-accelerated H.264 MP4 export via Android `MediaCodec` (`COLOR_FormatSurface` + EGL14 ES2 textured quad + `EGLExt.eglPresentationTimeANDROID`) and `MediaMuxer`.
  - Streaming background-Isolate GIF encoder (`GifEncoder` with `TransferableTypedData` per frame).
  - High-resolution PNG still snapshot export.
  - Post-export media validation (`MediaExtractor` + `MediaMetadataRetriever` for MP4; header/trailer verification for GIF/PNG) and Android `MediaStore` gallery saving.
- **`lib/state/`**: Riverpod 3 `Notifier`/`AsyncNotifier` state management with debounced autosave and lifecycle flush.
- **`lib/presentation/`**: Splash, Home, New Project, Templates, Export History, Settings, and the full Creative Editor (`Text`, `Style`, `Animate`, `Backdrop`, `Timing`, and `Export`).

---

## Setup & Build Instructions

### Prerequisites
- Flutter SDK (`3.47.9` or compatible stable channel)
- Android SDK (API 26–36) with Java 17

### Run Automated Tests & Static Analysis
```bash
flutter pub get
flutter analyze
flutter test
```

### Build Release APK
```bash
flutter build apk --release
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk`

---

## Implemented Features & Known Limitations

### Implemented
- **100% Offline Operation**: Zero backend, zero network permissions in release manifest, all 12 font families bundled locally.
- **Projects & Persistence**: Create, open, autosave, rename, duplicate, delete, schema migration, and corrupt-row recovery in SQLite.
- **Canvas & Aspect Ratios**: 9:16 Story/Reel, 1:1 Square, 4:5 Portrait, 16:9 Landscape, plus validated custom even dimensions up to 1920×1080 pixel budget.
- **Text & Styling**: Up to 4 independent text layers, multi-line text, drag-to-position with magnetic center snap, 12 bundled variable/static fonts across 6 categories, size, weight, italic, letter spacing, line height, opacity, rotation, drop shadow, and outline stroke.
- **Animation Engine**: 13 Entrance presets (including Typewriter, Word Reveal, Char Reveal, Blur Reveal), 6 Advanced presets (Char Stagger, Word Stagger, Tracking Reveal, Mask Reveal, Gradient Sweep, Glitch Reveal), 8 Continuous presets (including Wave, Floating, Pulse, Flicker), and 7 Exit presets, with 7 easing curves.
- **Timeline**: Play, pause, restart, loop, draggable playhead scrubbing, phase breakdown bar, and clamped non-overlapping timing controls.
- **Background Studio**: Solid, linear gradient, radial gradient, built-in presets, and local gallery image import with fit/fill, zoom, and dark overlay.
- **Export Engine**: Real H.264 MP4 (720p/1080p), looping animated GIF (background Isolate), and still PNG export with live progress, safe cancellation, file validation, MediaStore gallery save, in-app playback preview, Export History, and Android native share sheet.
- **Undo/Redo**: Full editing history across text, style, position, animation, background, and timing.

### Known Limitations
- **Audio**: Compositions are visual-only (`Audio disabled`); background music/SFX mixing is not included in this version.
- **GIF Dimensions**: Animated GIF exports are automatically bounded to 540px/420px short side and 12–20 FPS to keep mobile memory usage and file sizes practical.
- **Multi-layer Animation**: Multiple text layers currently share the project's primary animation and timing configuration for cohesive single-card motion.
