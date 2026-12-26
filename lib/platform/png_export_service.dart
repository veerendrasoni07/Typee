import 'dart:io';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/platform/frame_rasterizer.dart';
import 'package:typemotion/platform/mp4_export_service.dart';
import 'package:typemotion/platform/native_media_channel.dart';

class PngExportService {
  final NativeMediaChannel _mediaChannel;
  final AssetManager _assetManager;

  PngExportService({
    NativeMediaChannel? mediaChannel,
    AssetManager? assetManager,
  })  : _mediaChannel = mediaChannel ?? NativeMediaChannel(),
        _assetManager = assetManager ?? AssetManager();

  Future<ExportExecutionResult> export({
    required Project project,
    required ExportConfig config,
    required ExportCancellationToken token,
    required void Function(double progress, String status) onProgress,
  }) async {
    final (targetW, targetH) =
        config.computeTargetDimensions(project.width, project.height);
    final exportsDir = await _assetManager.getExportsDir();
    final safeBase = project.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = '${safeBase.isEmpty ? "TypeMotion" : safeBase}_$stamp.png';
    final finalPath = p.join(exportsDir.path, fileName);

    Map<String, ui.Image> images = {};
    Map<String, CachedSvgPicture> svgs = {};
    try {
      onProgress(0.2, 'Rendering high-res still frame...');
      images = await FrameRasterizer.loadProjectImages(project);
      svgs = await FrameRasterizer.loadProjectSvgs(project);
      if (token.isCancelled) throw const ExportCancelledException();

      final pngBytes = await FrameRasterizer.renderFramePng(
        project: project,
        timeSec: config.stillTimestampSec
            .clamp(0.0, project.timing.totalDurationSec),
        width: targetW,
        height: targetH,
        loadedImages: images,
        loadedSvgs: svgs,
        transparentBackground: config.transparentBackground,
      );
      if (token.isCancelled) throw const ExportCancelledException();

      onProgress(0.8, 'Writing PNG file...');
      final outFile = File(finalPath);
      await outFile.writeAsBytes(pngBytes, flush: true);

      // Validate PNG header
      if (pngBytes.length < 16 ||
          pngBytes[0] != 0x89 ||
          pngBytes[1] != 0x50 ||
          pngBytes[2] != 0x4E ||
          pngBytes[3] != 0x47) {
        throw StateError('PNG validation failed.');
      }

      final galleryUri = await _mediaChannel.saveToGallery(
        sourcePath: finalPath,
        displayName: fileName,
        mimeType: 'image/png',
      );

      onProgress(1.0, 'PNG saved');
      return ExportExecutionResult(
        filePath: finalPath,
        galleryUri: galleryUri,
        width: targetW,
        height: targetH,
        durationSec: 0.0,
        fileSizeBytes: pngBytes.length,
      );
    } catch (_) {
      final f = File(finalPath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      FrameRasterizer.disposeImages(images);
      FrameRasterizer.disposeSvgs(svgs);
    }
  }
}
