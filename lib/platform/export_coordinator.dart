import 'package:typemotion/data/export_repository.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/export_record.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/platform/gif_export_service.dart';
import 'package:typemotion/platform/mp4_export_service.dart';
import 'package:typemotion/platform/png_export_service.dart';
import 'package:uuid/uuid.dart';

class ExportCoordinator {
  final Mp4ExportService _mp4Service;
  final GifExportService _gifService;
  final PngExportService _pngService;
  final ExportRepository _exportRepository;
  static const _uuid = Uuid();

  ExportCoordinator({
    Mp4ExportService? mp4Service,
    GifExportService? gifService,
    PngExportService? pngService,
    ExportRepository? exportRepository,
  })  : _mp4Service = mp4Service ?? Mp4ExportService(),
        _gifService = gifService ?? GifExportService(),
        _pngService = pngService ?? PngExportService(),
        _exportRepository = exportRepository ?? ExportRepository();

  Future<ExportRecord> runExport({
    required Project project,
    required ExportConfig config,
    required ExportCancellationToken token,
    required void Function(double progress, String status) onProgress,
  }) async {
    final validationErr = config.validate(
      project.width,
      project.height,
      project.timing.totalDurationSec,
    );
    if (validationErr != null) {
      throw ArgumentError(validationErr);
    }

    final ExportExecutionResult result;
    switch (config.format) {
      case ExportFormat.mp4:
        result = await _mp4Service.export(
          project: project,
          config: config,
          token: token,
          onProgress: onProgress,
        );
      case ExportFormat.gif:
        result = await _gifService.export(
          project: project,
          config: config,
          token: token,
          onProgress: onProgress,
        );
      case ExportFormat.png:
        result = await _pngService.export(
          project: project,
          config: config,
          token: token,
          onProgress: onProgress,
        );
    }

    final record = ExportRecord(
      id: _uuid.v4(),
      projectId: project.id,
      projectName: project.name,
      filePath: result.filePath,
      galleryUri: result.galleryUri,
      format: config.format.extension,
      width: result.width,
      height: result.height,
      durationSec: result.durationSec,
      fileSizeBytes: result.fileSizeBytes,
      createdAt: DateTime.now(),
    );

    await _exportRepository.addRecord(record);
    return record;
  }
}
