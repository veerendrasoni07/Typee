import 'dart:io';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/platform/frame_rasterizer.dart';
import 'package:typemotion/platform/native_media_channel.dart';

class ExportCancelledException implements Exception {
  const ExportCancelledException();
  @override
  String toString() => 'Export was cancelled.';
}

class ExportCancellationToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

class ExportExecutionResult {
  final String filePath;
  final String? galleryUri;
  final int width;
  final int height;
  final double durationSec;
  final int fileSizeBytes;

  const ExportExecutionResult({
    required this.filePath,
    this.galleryUri,
    required this.width,
    required this.height,
    required this.durationSec,
    required this.fileSizeBytes,
  });
}

class Mp4ExportService {
  final NativeMediaChannel _mediaChannel;
  final AssetManager _assetManager;

  Mp4ExportService({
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
    final fps = config.fps.clamp(24, 60);
    final durationSec = project.timing.totalDurationSec;
    final totalFrames = (durationSec * fps).round().clamp(1, 3600);

    // Storage pre-flight check (require at least 35 MB free)
    final freeBytes = await _mediaChannel.getAvailableStorageBytes();
    if (freeBytes >= 0 && freeBytes < 35 * 1024 * 1024) {
      throw const FileSystemException(
        'Insufficient device storage. Free at least 35 MB and try again.',
      );
    }

    final exportsDir = await _assetManager.getExportsDir();
    final safeBase = project.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = '${safeBase.isEmpty ? "TypeMotion" : safeBase}_$stamp.mp4';
    final tempPath = p.join(
      (await _assetManager.getTempDir()).path,
      'tmp_$fileName',
    );
    final finalPath = p.join(exportsDir.path, fileName);

    final baseBitrate =
        config.resolution == ExportResolution.p1080 ? 8000000 : 4500000;
    final bitrate = (baseBitrate * config.quality.factor).round();

    Map<String, ui.Image> images = {};
    Map<String, CachedSvgPicture> svgs = {};
    bool encoderStarted = false;

    try {
      onProgress(0.02, 'Preparing composition...');
      images = await FrameRasterizer.loadProjectImages(project);
      svgs = await FrameRasterizer.loadProjectSvgs(project);
      if (token.isCancelled) throw const ExportCancelledException();

      onProgress(0.05, 'Initializing H.264 encoder...');
      await _mediaChannel.startMp4Export(
        outputPath: tempPath,
        width: targetW,
        height: targetH,
        fps: fps,
        bitrate: bitrate,
      );
      encoderStarted = true;

      for (int i = 0; i < totalFrames; i++) {
        if (token.isCancelled) throw const ExportCancelledException();

        final timeSec = i / fps;
        final rgbaBytes = await FrameRasterizer.renderFrameRgba(
          project: project,
          timeSec: timeSec,
          width: targetW,
          height: targetH,
          loadedImages: images,
          loadedSvgs: svgs,
        );

        if (token.isCancelled) throw const ExportCancelledException();

        await _mediaChannel.appendMp4Frame(
          rgbaBytes: rgbaBytes,
          frameIndex: i,
        );

        final progress = 0.06 + (0.86 * (i + 1) / totalFrames);
        onProgress(progress, 'Encoding frame ${i + 1} of $totalFrames');
        // Yield briefly so UI stays responsive for progress and cancellation
        if (i % 2 == 0) {
          await Future<void>.delayed(Duration.zero);
        }
      }

      onProgress(0.94, 'Finalizing MP4 container...');
      final encodedSize = await _mediaChannel.finishMp4Export();
      encoderStarted = false;

      if (encodedSize <= 0) {
        throw StateError('Encoded MP4 file is empty.');
      }

      onProgress(0.97, 'Validating video file...');
      final validation = await _mediaChannel.validateMp4(tempPath);
      if (!validation.valid) {
        throw StateError(
          'MP4 validation failed: ${validation.reason ?? "corrupt output"}',
        );
      }

      final tempFile = File(tempPath);
      if (!await tempFile.exists()) {
        throw const FileSystemException('Encoded MP4 temp file missing.');
      }
      await tempFile.copy(finalPath);
      await tempFile.delete();

      final galleryUri = await _mediaChannel.saveToGallery(
        sourcePath: finalPath,
        displayName: fileName,
        mimeType: 'video/mp4',
      );

      onProgress(1.0, 'Export complete');
      return ExportExecutionResult(
        filePath: finalPath,
        galleryUri: galleryUri,
        width: validation.width,
        height: validation.height,
        durationSec: validation.durationMs / 1000.0,
        fileSizeBytes: validation.sizeBytes,
      );
    } catch (e) {
      if (encoderStarted) {
        await _mediaChannel.cancelMp4Export();
      }
      for (final path in [tempPath, finalPath]) {
        final f = File(path);
        if (await f.exists()) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
      rethrow;
    } finally {
      FrameRasterizer.disposeImages(images);
      FrameRasterizer.disposeSvgs(svgs);
    }
  }
}
