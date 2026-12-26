import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/data/export_repository.dart';
import 'package:typemotion/data/local_database.dart';
import 'package:typemotion/data/project_repository.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/effect_item.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/domain/models/mask_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';
import 'package:typemotion/platform/export_coordinator.dart';
import 'package:typemotion/platform/gif_export_service.dart';
import 'package:typemotion/platform/mp4_export_service.dart';
import 'package:typemotion/platform/native_media_channel.dart';
import 'package:typemotion/platform/png_export_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ProjectRepository projectRepo;
  late ExportRepository exportRepo;
  late AssetManager assetManager;
  late NativeMediaChannel mediaChannel;
  late ExportCoordinator exportCoordinator;

  setUpAll(() async {
    await LocalDatabase.instance.database;
    assetManager = AssetManager();
    projectRepo = ProjectRepository(assetManager: assetManager);
    exportRepo = ExportRepository();
    mediaChannel = NativeMediaChannel();
    exportCoordinator = ExportCoordinator(
      mp4Service: Mp4ExportService(
        mediaChannel: mediaChannel,
        assetManager: assetManager,
      ),
      gifService: GifExportService(
        mediaChannel: mediaChannel,
        assetManager: assetManager,
      ),
      pngService: PngExportService(
        mediaChannel: mediaChannel,
        assetManager: assetManager,
      ),
      exportRepository: exportRepo,
    );
  });

  testWidgets(
      'Workflows 1-5: persistence, MP4 export, GIF export, duplicate, delete',
      (tester) async {
    final now = DateTime.now();
    final project = Project(
      id: 'it_proj_${now.millisecondsSinceEpoch}',
      name: 'E2E Motion Test',
      createdAt: now,
      updatedAt: now,
      width: 1080,
      height: 1920,
      nodes: [
        const CompositionLayer(
          id: 'shape_bg',
          name: 'Accent Star',
          type: LayerType.shape,
          x: 0.5,
          y: 0.25,
          width: 0.25,
          height: 0.16,
          zIndex: 0,
          endTimeSec: 2.0,
          shapeData: ShapeLayerData(kind: ShapeKind.star),
          tracks: [
            PropertyTrack(
              property: AnimatableProperty.rotationDeg,
              keyframes: [
                Keyframe(id: 'k1', timeSec: 0.0, value: 0.0),
                Keyframe(id: 'k2', timeSec: 2.0, value: 180.0),
              ],
            ),
          ],
          effects: [
            EffectItem(id: 'fx1', type: EffectType.glow, intensity: 0.8),
          ],
        ),
        const CompositionLayer(
          id: 'svg_emblem',
          name: 'Spark',
          type: LayerType.svg,
          x: 0.5,
          y: 0.78,
          width: 0.22,
          height: 0.14,
          zIndex: 1,
          endTimeSec: 2.0,
          svgData: SvgLayerData(builtinId: 'spark_badge'),
        ),
        CompositionLayer.fromTextLayer(
          const TextLayer(
            id: 'l1',
            text: 'TYPEMOTION\nLIVE EXPORT',
            fontFamily: 'Syne',
            fontSize: 84,
            fontWeight: 700,
            colorValue: 0xFFFFFFFF,
            extrusionEnabled: true,
            extrusionDepth: 8,
          ),
          zIndex: 2,
          animation: const AnimationConfig(
            entranceId: 'word_stagger',
            exitId: 'fade_out',
            continuousId: 'floating',
            easing: EasingType.cubic,
          ),
          endTimeSec: 2.0,
          entranceDurationSec: 0.7,
          exitDurationSec: 0.5,
        ).copyWith(
          mask: const MaskConfig(
            type: MaskShapeType.rectangle,
            width: 0.95,
            height: 0.95,
          ),
        ),
      ],
      background: const BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF140F2D, 0xFF4C1D95, 0xFF09090F],
        animatedGradient: true,
        patternType: BackgroundPatternType.grid,
      ),
      timing: const TimingConfig(
        totalDurationSec: 2.0,
        entranceDurationSec: 0.7,
        exitDurationSec: 0.5,
        fps: 24,
      ),
    );

    // Workflow 1: Save -> Reopen from SQLite
    await projectRepo.saveProject(project);
    final reopened = await projectRepo.getProjectById(project.id);
    expect(reopened, isNotNull);
    expect(reopened!.name, 'E2E Motion Test');
    expect(reopened.primaryLayer.text, 'TYPEMOTION\nLIVE EXPORT');

    // Workflow 2: Real H.264 MP4 Export + MediaExtractor/Retriever Validation
    final mp4Token = ExportCancellationToken();
    double lastMp4Progress = 0.0;
    final mp4Record = await exportCoordinator.runExport(
      project: reopened,
      config: const ExportConfig(
        format: ExportFormat.mp4,
        resolution: ExportResolution.p720,
        quality: ExportQuality.high,
        fps: 24,
      ),
      token: mp4Token,
      onProgress: (p, _) => lastMp4Progress = p,
    );
    expect(lastMp4Progress, 1.0);
    expect(File(mp4Record.filePath).existsSync(), isTrue);
    expect(mp4Record.fileSizeBytes, greaterThan(1000));
    expect(mp4Record.width, 720);
    expect(mp4Record.height, 1280);
    expect(mp4Record.durationSec, greaterThan(1.5));

    final mp4Validation = await mediaChannel.validateMp4(mp4Record.filePath);
    expect(mp4Validation.valid, isTrue, reason: mp4Validation.reason);

    // Workflow 3: Real Streaming GIF Export + Header/Trailer Validation
    final gifToken = ExportCancellationToken();
    final gifRecord = await exportCoordinator.runExport(
      project: reopened,
      config: const ExportConfig(
        format: ExportFormat.gif,
        resolution: ExportResolution.p720,
        quality: ExportQuality.standard,
        fps: 15,
      ),
      token: gifToken,
      onProgress: (_, _) {},
    );
    final gifFile = File(gifRecord.filePath);
    expect(gifFile.existsSync(), isTrue);
    expect(gifRecord.fileSizeBytes, greaterThan(500));
    final gifBytes = await gifFile.readAsBytes();
    expect(String.fromCharCodes(gifBytes.take(6)), 'GIF89a');
    expect(gifBytes.last, 0x3B);

    // PNG snapshot check as well
    final pngRecord = await exportCoordinator.runExport(
      project: reopened,
      config: const ExportConfig(
        format: ExportFormat.png,
        resolution: ExportResolution.p720,
        stillTimestampSec: 1.0,
      ),
      token: ExportCancellationToken(),
      onProgress: (_, _) {},
    );
    expect(File(pngRecord.filePath).existsSync(), isTrue);
    expect(pngRecord.fileSizeBytes, greaterThan(500));

    // Workflow 4: Duplicate Project -> Modify Duplicate -> Confirm Original Unchanged
    final duplicated = await projectRepo.duplicateProject(reopened);
    expect(duplicated.id, isNot(reopened.id));
    final modifiedDup = duplicated.withPrimaryLayer(
      duplicated.primaryLayer.copyWith(text: 'Modified Copy'),
    );
    await projectRepo.saveProject(modifiedDup);

    final originalReloaded = await projectRepo.getProjectById(reopened.id);
    expect(originalReloaded!.primaryLayer.text, 'TYPEMOTION\nLIVE EXPORT');

    // Workflow 5: Delete Projects & Exported Test Artifacts
    await projectRepo.deleteProject(reopened.id);
    await projectRepo.deleteProject(duplicated.id);
    expect(await projectRepo.getProjectById(reopened.id), isNull);
    expect(await projectRepo.getProjectById(duplicated.id), isNull);

    for (final rec in [mp4Record, gifRecord, pngRecord]) {
      final f = File(rec.filePath);
      if (f.existsSync()) f.deleteSync();
      await exportRepo.deleteRecord(rec.id);
    }
  });
}
