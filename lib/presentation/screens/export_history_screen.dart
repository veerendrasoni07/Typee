import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/domain/models/export_record.dart';
import 'package:typemotion/presentation/widgets/common/empty_state.dart';
import 'package:typemotion/state/export_notifier.dart';
import 'package:video_player/video_player.dart';

class ExportHistoryScreen extends ConsumerWidget {
  const ExportHistoryScreen({super.key});

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _shareRecord(BuildContext context, ExportRecord record) async {
    final file = File(record.filePath);
    if (!await file.exists()) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exported file is no longer on device.')),
      );
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(record.filePath)],
        text: record.projectName,
      ),
    );
  }

  void _previewRecord(BuildContext context, ExportRecord record) {
    showDialog<void>(
      context: context,
      builder: (_) => _ExportMediaPreviewDialog(record: record),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(exportHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export History'),
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Could not load exports',
          subtitle: err.toString(),
        ),
        data: (records) {
          if (records.isEmpty) {
            return const EmptyStateView(
              icon: Icons.movie_creation_outlined,
              title: 'No Exports Yet',
              subtitle:
                  'Export your compositions as MP4 video, animated GIF, or still PNG to see them here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, idx) {
              final r = records[idx];
              final exists = File(r.filePath).existsSync();
              final dateStr = DateFormat('MMM d, h:mm a').format(r.createdAt);

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        r.format.toUpperCase(),
                        style: AppTypography.numericMono.copyWith(
                          color: r.format == 'mp4'
                              ? AppColors.primaryBright
                              : AppColors.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.projectName,
                            style: AppTypography.headingSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${r.width}×${r.height} · ${_formatSize(r.fileSizeBytes)} · $dateStr',
                            style: AppTypography.bodySmall,
                          ),
                          if (!exists)
                            Text(
                              'Local file deleted',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.warning,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (exists) ...[
                      IconButton(
                        tooltip: 'Preview',
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        onPressed: () => _previewRecord(context, r),
                      ),
                      IconButton(
                        tooltip: 'Share',
                        icon: const Icon(Icons.share_rounded),
                        onPressed: () => _shareRecord(context, r),
                      ),
                    ],
                    IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textTertiary,
                      ),
                      onPressed: () async {
                        final file = File(r.filePath);
                        if (await file.exists()) {
                          try {
                            await file.delete();
                          } catch (_) {}
                        }
                        await ref
                            .read(exportHistoryProvider.notifier)
                            .deleteRecord(r.id);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ExportMediaPreviewDialog extends StatefulWidget {
  final ExportRecord record;
  const _ExportMediaPreviewDialog({required this.record});

  @override
  State<_ExportMediaPreviewDialog> createState() =>
      _ExportMediaPreviewDialogState();
}

class _ExportMediaPreviewDialogState extends State<_ExportMediaPreviewDialog> {
  VideoPlayerController? _videoController;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.record.format == 'mp4') {
      final ctrl = VideoPlayerController.file(File(widget.record.filePath));
      _videoController = ctrl;
      ctrl.initialize().then((_) {
        if (!mounted) return;
        ctrl.setLooping(true);
        ctrl.play();
        setState(() {});
      }).catchError((e) {
        if (!mounted) return;
        setState(() => _error = 'Unable to play video: $e');
      });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.projectName,
                    style: AppTypography.headingSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: _error != null
                  ? Text(_error!, style: AppTypography.bodySmall)
                  : r.format == 'mp4'
                      ? (_videoController != null &&
                              _videoController!.value.isInitialized
                          ? AspectRatio(
                              aspectRatio: _videoController!.value.aspectRatio,
                              child: VideoPlayer(_videoController!),
                            )
                          : const Padding(
                              padding: EdgeInsets.all(32),
                              child: CircularProgressIndicator(),
                            ))
                      : Image.file(
                          File(r.filePath),
                          fit: BoxFit.contain,
                        ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      files: [XFile(r.filePath)],
                      text: r.projectName,
                    ),
                  );
                },
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
