import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/platform/frame_rasterizer.dart';
import 'package:typemotion/platform/mp4_export_service.dart';
import 'package:typemotion/platform/native_media_channel.dart';

class GifExportService {
  final NativeMediaChannel _mediaChannel;
  final AssetManager _assetManager;

  GifExportService({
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
    final gifFps = config.fps.clamp(12, 20);
    final durationSec = project.timing.totalDurationSec;
    final totalFrames = (durationSec * gifFps).round().clamp(1, 360);
    final frameDelayCs = (100 / gifFps).round().clamp(4, 20);

    final freeBytes = await _mediaChannel.getAvailableStorageBytes();
    if (freeBytes >= 0 && freeBytes < 25 * 1024 * 1024) {
      throw const FileSystemException(
        'Insufficient device storage for GIF export.',
      );
    }

    final exportsDir = await _assetManager.getExportsDir();
    final safeBase = project.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = '${safeBase.isEmpty ? "TypeMotion" : safeBase}_$stamp.gif';
    final tempPath = p.join(
      (await _assetManager.getTempDir()).path,
      'tmp_$fileName',
    );
    final finalPath = p.join(exportsDir.path, fileName);

    final samplingFactor = config.quality == ExportQuality.ultra
        ? 4
        : (config.quality == ExportQuality.high ? 8 : 14);

    Map<String, ui.Image> images = {};
    Map<String, CachedSvgPicture> svgs = {};
    Isolate? workerIsolate;
    ReceivePort? receivePort;

    try {
      onProgress(0.02, 'Preparing GIF pipeline...');
      images = await FrameRasterizer.loadProjectImages(project);
      svgs = await FrameRasterizer.loadProjectSvgs(project);
      if (token.isCancelled) throw const ExportCancelledException();

      receivePort = ReceivePort();
      final readyCompleter = Completer<SendPort>();
      final doneCompleter = Completer<int>();

      receivePort.listen((message) {
        if (message is SendPort) {
          if (!readyCompleter.isCompleted) readyCompleter.complete(message);
        } else if (message is Map && message['type'] == 'done') {
          if (!doneCompleter.isCompleted) {
            doneCompleter.complete((message['sizeBytes'] as num).toInt());
          }
        } else if (message is Map && message['type'] == 'error') {
          if (!doneCompleter.isCompleted) {
            doneCompleter.completeError(
              StateError(message['message'] as String? ?? 'GIF isolate error'),
            );
          }
        }
      });

      workerIsolate = await Isolate.spawn(
        _gifIsolateEntry,
        _GifIsolateInit(
          replyPort: receivePort.sendPort,
          outputPath: tempPath,
          width: targetW,
          height: targetH,
          frameDelayCs: frameDelayCs,
          samplingFactor: samplingFactor,
        ),
      );

      final workerPort = await readyCompleter.future;

      for (int i = 0; i < totalFrames; i++) {
        if (token.isCancelled) throw const ExportCancelledException();

        final timeSec = i / gifFps;
        final rgbaBytes = await FrameRasterizer.renderFrameRgba(
          project: project,
          timeSec: timeSec,
          width: targetW,
          height: targetH,
          loadedImages: images,
          loadedSvgs: svgs,
        );
        if (token.isCancelled) throw const ExportCancelledException();

        final ackPort = ReceivePort();
        workerPort.send({
          'type': 'frame',
          'rgba': TransferableTypedData.fromList([rgbaBytes]),
          'ack': ackPort.sendPort,
        });
        await ackPort.first;
        ackPort.close();

        final progress = 0.05 + (0.85 * (i + 1) / totalFrames);
        onProgress(progress, 'Quantizing GIF frame ${i + 1} of $totalFrames');
      }

      if (token.isCancelled) throw const ExportCancelledException();
      onProgress(0.93, 'Finalizing animated GIF...');
      workerPort.send({'type': 'finish'});

      final sizeBytes = await doneCompleter.future;
      if (sizeBytes <= 0) {
        throw StateError('Generated GIF file is empty.');
      }

      onProgress(0.97, 'Validating GIF file...');
      final valid = await _validateGifFile(tempPath);
      if (!valid) {
        throw StateError('Generated GIF failed header/trailer validation.');
      }

      final tempFile = File(tempPath);
      await tempFile.copy(finalPath);
      await tempFile.delete();

      final galleryUri = await _mediaChannel.saveToGallery(
        sourcePath: finalPath,
        displayName: fileName,
        mimeType: 'image/gif',
      );

      onProgress(1.0, 'GIF export complete');
      return ExportExecutionResult(
        filePath: finalPath,
        galleryUri: galleryUri,
        width: targetW,
        height: targetH,
        durationSec: totalFrames / gifFps,
        fileSizeBytes: sizeBytes,
      );
    } catch (e) {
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
      workerIsolate?.kill(priority: Isolate.immediate);
      receivePort?.close();
      FrameRasterizer.disposeImages(images);
      FrameRasterizer.disposeSvgs(svgs);
    }
  }

  Future<bool> _validateGifFile(String path) async {
    final file = File(path);
    if (!await file.exists()) return false;
    final len = await file.length();
    if (len < 32) return false;
    final raf = await file.open();
    try {
      final header = await raf.read(6);
      final headerStr = String.fromCharCodes(header);
      if (headerStr != 'GIF89a' && headerStr != 'GIF87a') return false;
      await raf.setPosition(len - 1);
      final trailer = await raf.read(1);
      return trailer.isNotEmpty && trailer[0] == 0x3B;
    } finally {
      await raf.close();
    }
  }
}

class _GifIsolateInit {
  final SendPort replyPort;
  final String outputPath;
  final int width;
  final int height;
  final int frameDelayCs;
  final int samplingFactor;

  _GifIsolateInit({
    required this.replyPort,
    required this.outputPath,
    required this.width,
    required this.height,
    required this.frameDelayCs,
    required this.samplingFactor,
  });
}

void _gifIsolateEntry(_GifIsolateInit init) {
  final commandPort = ReceivePort();
  init.replyPort.send(commandPort.sendPort);

  final encoder = img.GifEncoder(
    repeat: 0,
    delay: init.frameDelayCs,
    numColors: 256,
    quantizerType: img.QuantizerType.neural,
    samplingFactor: init.samplingFactor,
    dither: img.DitherKernel.floydSteinberg,
    dispose: 2,
  );

  commandPort.listen((msg) async {
    if (msg is! Map) return;
    try {
      if (msg['type'] == 'frame') {
        final transferable = msg['rgba'] as TransferableTypedData;
        final ack = msg['ack'] as SendPort;
        final bytes = transferable.materialize().asUint8List();

        final frameImage = img.Image.fromBytes(
          width: init.width,
          height: init.height,
          bytes: bytes.buffer,
          bytesOffset: bytes.offsetInBytes,
          numChannels: 4,
          order: img.ChannelOrder.rgba,
        );
        encoder.addFrame(frameImage, duration: init.frameDelayCs);
        ack.send(true);
      } else if (msg['type'] == 'finish') {
        final gifBytes = encoder.finish();
        if (gifBytes == null || gifBytes.isEmpty) {
          init.replyPort.send({
            'type': 'error',
            'message': 'GifEncoder returned empty bytes',
          });
        } else {
          final file = File(init.outputPath);
          await file.parent.create(recursive: true);
          await file.writeAsBytes(gifBytes, flush: true);
          init.replyPort.send({
            'type': 'done',
            'sizeBytes': gifBytes.length,
          });
        }
        commandPort.close();
      }
    } catch (e) {
      init.replyPort.send({
        'type': 'error',
        'message': e.toString(),
      });
      commandPort.close();
    }
  });
}
