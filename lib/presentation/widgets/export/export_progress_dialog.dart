import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/domain/models/export_record.dart';
import 'package:typemotion/state/export_notifier.dart';
import 'package:video_player/video_player.dart';

class ExportProgressDialog extends ConsumerStatefulWidget {
  const ExportProgressDialog({super.key});

  @override
  ConsumerState<ExportProgressDialog> createState() =>
      _ExportProgressDialogState();
}

class _ExportProgressDialogState extends ConsumerState<ExportProgressDialog> {
  VideoPlayerController? _videoController;
  String? _initializedRecordId;

  void _initVideoIfNeeded(ExportRecord record) {
    if (record.format != 'mp4' || _initializedRecordId == record.id) return;
    _initializedRecordId = record.id;
    _videoController?.dispose();
    final ctrl = VideoPlayerController.file(File(record.filePath));
    _videoController = ctrl;
    ctrl.initialize().then((_) {
      if (!mounted) return;
      ctrl.setLooping(true);
      ctrl.play();
      setState(() {});
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  String _fmtSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final job = ref.watch(exportJobProvider);
    if (job.phase == ExportPhase.success && job.result != null) {
      _initVideoIfNeeded(job.result!);
    }

    return PopScope(
      canPop: !job.isRunning,
      child: Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: switch (job.phase) {
            ExportPhase.idle || ExportPhase.running => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rendering Composition',
                      style: AppTypography.headingMedium),
                  const SizedBox(height: 6),
                  Text(
                    job.statusMessage,
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: job.progress > 0 ? job.progress : null,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceHighlight,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${(job.progress * 100).round()}%',
                      style: AppTypography.numericMono,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        ref.read(exportJobProvider.notifier).cancelExport();
                      },
                      child: const Text('Cancel Export'),
                    ),
                  ),
                ],
              ),
            ExportPhase.cancelled => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cancel_outlined,
                    size: 40,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text('Export Cancelled', style: AppTypography.headingMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Temporary files were cleaned up safely.',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ExportPhase.failed => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 42,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text('Export Failed', style: AppTypography.headingMedium),
                  const SizedBox(height: 8),
                  Text(
                    job.errorMessage ?? 'An unexpected encoding error occurred.',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ExportPhase.success => _buildSuccessView(context, job.result!),
          },
        ),
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, ExportRecord record) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Export Ready', style: AppTypography.headingMedium),
            ),
            Text(
              _fmtSize(record.fileSizeBytes),
              style: AppTypography.numericMono,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: record.format == 'mp4'
                ? (_videoController != null &&
                        _videoController!.value.isInitialized
                    ? AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: VideoPlayer(_videoController!),
                      )
                    : Container(
                        height: 160,
                        color: AppColors.background,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(),
                      ))
                : Image.file(
                    File(record.filePath),
                    fit: BoxFit.contain,
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${record.width}×${record.height} · ${record.format.toUpperCase()}'
          '${record.galleryUri != null ? " · Saved to Gallery" : ""}',
          style: AppTypography.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      files: [XFile(record.filePath)],
                      text: record.projectName,
                    ),
                  );
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
