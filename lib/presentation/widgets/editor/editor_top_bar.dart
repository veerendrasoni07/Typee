import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';

class EditorTopBar extends StatelessWidget {
  final String projectName;
  final bool canUndo;
  final bool canRedo;
  final bool isPlaying;
  final bool showSafeGuides;
  final bool isSaving;
  final VoidCallback onBack;
  final VoidCallback onRename;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onToggleGuides;
  final VoidCallback onTogglePreview;
  final VoidCallback onExport;

  const EditorTopBar({
    super.key,
    required this.projectName,
    required this.canUndo,
    required this.canRedo,
    required this.isPlaying,
    required this.showSafeGuides,
    required this.isSaving,
    required this.onBack,
    required this.onRename,
    required this.onUndo,
    required this.onRedo,
    required this.onToggleGuides,
    required this.onTogglePreview,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back to Home',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            onPressed: onBack,
          ),
          Expanded(
            child: GestureDetector(
              onTap: onRename,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    projectName,
                    style: AppTypography.headingSmall.copyWith(fontSize: 13.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    isSaving ? 'Saving...' : 'Saved locally',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 10,
                      color: isSaving
                          ? AppColors.primaryBright
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Undo',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
            icon: Icon(
              Icons.undo_rounded,
              size: 19,
              color: canUndo ? AppColors.textPrimary : AppColors.textTertiary,
            ),
            onPressed: canUndo ? onUndo : null,
          ),
          IconButton(
            tooltip: 'Redo',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
            icon: Icon(
              Icons.redo_rounded,
              size: 19,
              color: canRedo ? AppColors.textPrimary : AppColors.textTertiary,
            ),
            onPressed: canRedo ? onRedo : null,
          ),
          IconButton(
            tooltip: 'Safe Guides',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
            icon: Icon(
              Icons.grid_on_rounded,
              size: 18,
              color: showSafeGuides
                  ? AppColors.secondary
                  : AppColors.textSecondary,
            ),
            onPressed: onToggleGuides,
          ),
          IconButton(
            tooltip: isPlaying ? 'Pause' : 'Preview',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: Icon(
              isPlaying
                  ? Icons.pause_circle_filled_rounded
                  : Icons.play_circle_filled_rounded,
              size: 22,
              color: AppColors.textPrimary,
            ),
            onPressed: onTogglePreview,
          ),
          const SizedBox(width: 2),
          FilledButton(
            onPressed: onExport,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Export',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
