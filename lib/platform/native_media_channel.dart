import 'package:flutter/services.dart';

class Mp4ValidationResult {
  final bool valid;
  final int width;
  final int height;
  final int durationMs;
  final int sizeBytes;
  final String? reason;

  const Mp4ValidationResult({
    required this.valid,
    this.width = 0,
    this.height = 0,
    this.durationMs = 0,
    this.sizeBytes = 0,
    this.reason,
  });
}

class NativeMediaChannel {
  static const MethodChannel _channel = MethodChannel('com.typemotion/media');

  Future<int> getAvailableStorageBytes() async {
    try {
      final res =
          await _channel.invokeMethod<int>('getAvailableStorageBytes');
      return res ?? -1;
    } on MissingPluginException {
      return -1;
    }
  }

  Future<void> startMp4Export({
    required String outputPath,
    required int width,
    required int height,
    required int fps,
    required int bitrate,
  }) async {
    await _channel.invokeMethod<bool>('startMp4Export', {
      'outputPath': outputPath,
      'width': width,
      'height': height,
      'fps': fps,
      'bitrate': bitrate,
    });
  }

  Future<void> appendMp4Frame({
    required Uint8List rgbaBytes,
    required int frameIndex,
  }) async {
    await _channel.invokeMethod<bool>('appendMp4Frame', {
      'rgbaBytes': rgbaBytes,
      'frameIndex': frameIndex,
    });
  }

  Future<int> finishMp4Export() async {
    final size = await _channel.invokeMethod<int>('finishMp4Export');
    return size ?? 0;
  }

  Future<void> cancelMp4Export() async {
    try {
      await _channel.invokeMethod<bool>('cancelMp4Export');
    } catch (_) {}
  }

  Future<Mp4ValidationResult> validateMp4(String path) async {
    final map = await _channel.invokeMapMethod<String, dynamic>(
      'validateMp4',
      {'path': path},
    );
    if (map == null) {
      return const Mp4ValidationResult(
        valid: false,
        reason: 'Empty validation response',
      );
    }
    return Mp4ValidationResult(
      valid: map['valid'] == true,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      reason: map['reason'] as String?,
    );
  }

  Future<String?> saveToGallery({
    required String sourcePath,
    required String displayName,
    required String mimeType,
  }) async {
    try {
      return await _channel.invokeMethod<String>('saveToGallery', {
        'sourcePath': sourcePath,
        'displayName': displayName,
        'mimeType': mimeType,
      });
    } catch (_) {
      return null;
    }
  }
}
