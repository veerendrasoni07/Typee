import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/data/export_repository.dart';
import 'package:typemotion/data/project_repository.dart';
import 'package:typemotion/data/settings_repository.dart';
import 'package:typemotion/data/template_repository.dart';
import 'package:typemotion/platform/export_coordinator.dart';
import 'package:typemotion/platform/gif_export_service.dart';
import 'package:typemotion/platform/mp4_export_service.dart';
import 'package:typemotion/platform/native_media_channel.dart';
import 'package:typemotion/platform/png_export_service.dart';

final assetManagerProvider = Provider<AssetManager>((ref) => AssetManager());

final nativeMediaChannelProvider =
    Provider<NativeMediaChannel>((ref) => NativeMediaChannel());

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepository(assetManager: ref.watch(assetManagerProvider));
});

final exportRepositoryProvider =
    Provider<ExportRepository>((ref) => ExportRepository());

final settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => SettingsRepository());

final templateRepositoryProvider =
    Provider<TemplateRepository>((ref) => TemplateRepository());

final exportCoordinatorProvider = Provider<ExportCoordinator>((ref) {
  final channel = ref.watch(nativeMediaChannelProvider);
  final assets = ref.watch(assetManagerProvider);
  return ExportCoordinator(
    mp4Service: Mp4ExportService(mediaChannel: channel, assetManager: assets),
    gifService: GifExportService(mediaChannel: channel, assetManager: assets),
    pngService: PngExportService(mediaChannel: channel, assetManager: assets),
    exportRepository: ref.watch(exportRepositoryProvider),
  );
});
