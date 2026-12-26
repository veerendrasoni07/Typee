import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/models/composition_layer.dart';

class LayersPanel extends StatelessWidget {
  final String projectId;
  final List<CompositionLayer> nodes;
  final String selectedNodeId;
  final AssetManager assetManager;
  final ValueChanged<String> onSelectNode;
  final VoidCallback onAddText;
  final ValueChanged<ShapeKind> onAddShape;
  final ValueChanged<String> onAddImage;
  final void Function({String? assetPath, String? svgContent, String? builtinId, String name}) onAddSvg;
  final VoidCallback onAddGroup;
  final VoidCallback onDuplicateSelected;
  final VoidCallback onRemoveSelected;
  final ValueChanged<String> onToggleVisibility;
  final ValueChanged<String> onToggleLock;
  final void Function(String id, int direction) onMoveZOrder;
  final ValueChanged<CompositionLayer> onUpdateNode;
  final ValueChanged<Alignment> onAlignSelected;

  const LayersPanel({
    super.key,
    required this.projectId,
    required this.nodes,
    required this.selectedNodeId,
    required this.assetManager,
    required this.onSelectNode,
    required this.onAddText,
    required this.onAddShape,
    required this.onAddImage,
    required this.onAddSvg,
    required this.onAddGroup,
    required this.onDuplicateSelected,
    required this.onRemoveSelected,
    required this.onToggleVisibility,
    required this.onToggleLock,
    required this.onMoveZOrder,
    required this.onUpdateNode,
    required this.onAlignSelected,
  });

  Future<void> _pickImage(BuildContext context) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2160,
        maxHeight: 2160,
      );
      if (picked == null) return;
      final saved = await assetManager.importImageForProject(
        projectId,
        picked.path,
        prefix: 'layer',
      );
      onAddImage(saved);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not import image: $e')),
      );
    }
  }

  Future<void> _pickSvg(BuildContext context) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['svg'],
      );
      if (files.isEmpty) return;
      final picked = files.first;
      final filePath = picked.path;
      if (filePath == null) return;
      final imported = await assetManager.importSvgForProject(
        projectId,
        filePath,
      );
      onAddSvg(
        assetPath: imported.path,
        svgContent: imported.sanitizedSvg,
        name: picked.name,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('SVG rejected: $e')),
      );
    }
  }

  IconData _iconForType(LayerType type) => switch (type) {
        LayerType.text => Icons.text_fields_rounded,
        LayerType.shape => Icons.category_outlined,
        LayerType.image => Icons.image_outlined,
        LayerType.svg => Icons.polyline_outlined,
        LayerType.group => Icons.folder_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final sorted = List<CompositionLayer>.from(nodes)
      ..sort((a, b) => b.zIndex.compareTo(a.zIndex)); // Topmost first
    final selected = nodes.firstWhere(
      (n) => n.id == selectedNodeId,
      orElse: () => nodes.first,
    );
    final groups = nodes
        .where((n) => n.type == LayerType.group && n.id != selected.id)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text('ADD LAYER', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _AddBtn(
                icon: Icons.text_fields_rounded,
                label: 'Text',
                onTap: () {
                  Haptics.light();
                  onAddText();
                },
              ),
              _AddBtn(
                icon: Icons.rounded_corner_rounded,
                label: 'Shape',
                onTap: () {
                  Haptics.light();
                  onAddShape(ShapeKind.roundedRect);
                },
              ),
              _AddBtn(
                icon: Icons.image_outlined,
                label: 'Image',
                onTap: () => _pickImage(context),
              ),
              _AddBtn(
                icon: Icons.auto_awesome_mosaic_outlined,
                label: 'Vector',
                onTap: () {
                  Haptics.light();
                  onAddSvg(builtinId: 'spark_badge', name: 'Spark Star');
                },
              ),
              _AddBtn(
                icon: Icons.upload_file_outlined,
                label: '.SVG',
                onTap: () => _pickSvg(context),
              ),
              _AddBtn(
                icon: Icons.create_new_folder_outlined,
                label: 'Group',
                onTap: () {
                  Haptics.light();
                  onAddGroup();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Selected layer quick actions
        Row(
          children: [
            Text('LAYER STACK (${nodes.length})', style: AppTypography.labelSmall),
            const Spacer(),
            IconButton(
              tooltip: 'Bring Forward',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.arrow_upward_rounded, size: 18),
              onPressed: () => onMoveZOrder(selected.id, 1),
            ),
            IconButton(
              tooltip: 'Send Backward',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.arrow_downward_rounded, size: 18),
              onPressed: () => onMoveZOrder(selected.id, -1),
            ),
            IconButton(
              tooltip: 'Duplicate Layer',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: onDuplicateSelected,
            ),
            if (nodes.length > 1)
              IconButton(
                tooltip: 'Delete Layer',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
                onPressed: onRemoveSelected,
              ),
          ],
        ),
        const SizedBox(height: 6),

        ...sorted.map((node) {
          final isSelected = node.id == selected.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () {
                Haptics.selection();
                onSelectNode(node.id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.16)
                      : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _iconForType(node.type),
                      size: 18,
                      color: isSelected
                          ? AppColors.primaryBright
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            node.name,
                            style: AppTypography.headingSmall.copyWith(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${node.type.label} · ${node.startTimeSec.toStringAsFixed(1)}s–${node.endTimeSec.toStringAsFixed(1)}s'
                            '${node.parentId != null ? " · Grouped" : ""}',
                            style: AppTypography.bodySmall.copyWith(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: node.visible ? 'Hide' : 'Show',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        node.visible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 17,
                        color: node.visible
                            ? AppColors.textSecondary
                            : AppColors.textTertiary,
                      ),
                      onPressed: () => onToggleVisibility(node.id),
                    ),
                    IconButton(
                      tooltip: node.locked ? 'Unlock' : 'Lock',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        node.locked ? Icons.lock_outline : Icons.lock_open_rounded,
                        size: 17,
                        color: node.locked
                            ? AppColors.warning
                            : AppColors.textTertiary,
                      ),
                      onPressed: () => onToggleLock(node.id),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const Divider(height: 22),
        Text('HIERARCHY, BLEND & ALIGN', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<LayerBlendMode>(
                initialValue: selected.blendMode,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Blend Mode',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                dropdownColor: AppColors.surfaceElevated,
                items: LayerBlendMode.values
                    .map(
                      (b) => DropdownMenuItem(value: b, child: Text(b.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) onUpdateNode(selected.copyWith(blendMode: v));
                },
              ),
            ),
            if (groups.isNotEmpty) ...[
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: selected.parentId,
                  decoration: const InputDecoration(
                    labelText: 'Parent Group',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  dropdownColor: AppColors.surfaceElevated,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...groups.map(
                      (g) => DropdownMenuItem<String?>(
                        value: g.id,
                        child: Text(g.name),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    onUpdateNode(
                      v == null
                          ? selected.copyWith(clearParent: true)
                          : selected.copyWith(parentId: v),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _AlignIcon(
              icon: Icons.align_horizontal_left_rounded,
              onTap: () => onAlignSelected(Alignment.centerLeft),
            ),
            _AlignIcon(
              icon: Icons.align_horizontal_center_rounded,
              onTap: () => onAlignSelected(Alignment.center),
            ),
            _AlignIcon(
              icon: Icons.align_horizontal_right_rounded,
              onTap: () => onAlignSelected(Alignment.centerRight),
            ),
            _AlignIcon(
              icon: Icons.align_vertical_top_rounded,
              onTap: () => onAlignSelected(Alignment.topCenter),
            ),
            _AlignIcon(
              icon: Icons.align_vertical_bottom_rounded,
              onTap: () => onAlignSelected(Alignment.bottomCenter),
            ),
          ],
        ),
      ],
    );
  }
}

class _AddBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AddBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 12)),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
      ),
    );
  }
}

class _AlignIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _AlignIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: IconButton(
        icon: Icon(icon, size: 19, color: AppColors.textSecondary),
        onPressed: () {
          Haptics.selection();
          onTap();
        },
      ),
    );
  }
}
