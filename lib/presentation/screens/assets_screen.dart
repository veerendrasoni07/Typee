import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/presentation/widgets/common/empty_state.dart';
import 'package:typemotion/state/providers.dart';

class AssetsScreen extends ConsumerStatefulWidget {
  const AssetsScreen({super.key});

  @override
  ConsumerState<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends ConsumerState<AssetsScreen> {
  List<LocalAssetEntry>? _assets;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ref.read(assetManagerProvider).listAllUserAssets();
    if (mounted) {
      setState(() {
        _assets = list;
        _loading = false;
      });
    }
  }

  String _fmtSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _deleteAsset(LocalAssetEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Local Asset?'),
        content: Text(
          'Delete "${entry.fileName}"? Any composition referencing this file will show a missing asset warning until replaced.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(assetManagerProvider).deleteAssetFile(entry.path);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Asset Library'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_assets == null || _assets!.isEmpty)
              ? const EmptyStateView(
                  icon: Icons.perm_media_outlined,
                  title: 'No Imported Assets',
                  subtitle:
                      'Images and SVG vector graphics you import into compositions are stored locally here.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _assets!.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final a = _assets![idx];
                    final date = DateFormat('MMM d · h:mm a').format(a.modifiedAt);
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: a.isSvg
                                ? Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: SvgPicture.file(File(a.path)),
                                  )
                                : Image.file(
                                    File(a.path),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.broken_image_outlined,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.fileName,
                                  style: AppTypography.headingSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${a.isSvg ? "SVG Vector" : "Image"} · ${_fmtSize(a.sizeBytes)} · $date',
                                  style: AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete Asset',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.textTertiary,
                            ),
                            onPressed: () => _deleteAsset(a),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
