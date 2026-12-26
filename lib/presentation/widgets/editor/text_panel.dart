import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/text_layer.dart';

class TextEditorPanel extends StatefulWidget {
  final List<TextLayer> layers;
  final int activeLayerIndex;
  final ValueChanged<TextLayer> onUpdateLayer;
  final ValueChanged<int> onSelectLayer;
  final VoidCallback onAddLayer;
  final VoidCallback onRemoveLayer;

  const TextEditorPanel({
    super.key,
    required this.layers,
    required this.activeLayerIndex,
    required this.onUpdateLayer,
    required this.onSelectLayer,
    required this.onAddLayer,
    required this.onRemoveLayer,
  });

  @override
  State<TextEditorPanel> createState() => _TextEditorPanelState();
}

class _TextEditorPanelState extends State<TextEditorPanel> {
  late final TextEditingController _controller;
  String _boundLayerId = '';

  TextLayer get _active => widget.layers.isNotEmpty
      ? widget.layers[widget.activeLayerIndex.clamp(0, widget.layers.length - 1)]
      : const TextLayer(id: 'layer_1');

  @override
  void initState() {
    super.initState();
    _boundLayerId = _active.id;
    _controller = TextEditingController(text: _active.text);
  }

  @override
  void didUpdateWidget(covariant TextEditorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final active = _active;
    if (active.id != _boundLayerId || _controller.text != active.text) {
      _boundLayerId = active.id;
      final selection = _controller.selection;
      _controller.text = active.text;
      if (selection.isValid && selection.end <= active.text.length) {
        _controller.selection = selection;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        // Layer selector row
        Row(
          children: [
            Text('LAYERS', style: AppTypography.labelSmall),
            const Spacer(),
            if (widget.layers.length < 4)
              TextButton.icon(
                onPressed: () {
                  Haptics.light();
                  widget.onAddLayer();
                },
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Layer', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            if (widget.layers.length > 1)
              TextButton.icon(
                onPressed: () {
                  Haptics.light();
                  widget.onRemoveLayer();
                },
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 16, color: AppColors.error),
                label: const Text(
                  'Remove',
                  style: TextStyle(fontSize: 12, color: AppColors.error),
                ),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: widget.layers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final l = widget.layers[idx];
              final selected = idx == widget.activeLayerIndex;
              final preview = l.text.trim().isEmpty
                  ? 'Layer ${idx + 1}'
                  : l.text.replaceAll('\n', ' ');
              return ChoiceChip(
                label: Text(
                  preview.length > 18
                      ? '${preview.substring(0, 18)}…'
                      : preview,
                ),
                selected: selected,
                onSelected: (_) {
                  Haptics.selection();
                  widget.onSelectLayer(idx);
                },
                selectedColor: AppColors.primary.withValues(alpha: 0.22),
                backgroundColor: AppColors.surfaceElevated,
                side: BorderSide(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
                labelStyle: AppTypography.bodySmall.copyWith(
                  color: selected
                      ? AppColors.primaryBright
                      : AppColors.textSecondary,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Text('TEXT CONTENT', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          maxLines: 4,
          minLines: 2,
          style: AppTypography.bodyMedium.copyWith(fontSize: 15),
          decoration: const InputDecoration(
            hintText: 'Type your message (supports line breaks)...',
          ),
          onChanged: (value) {
            widget.onUpdateLayer(active.copyWith(text: value));
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ALIGNMENT', style: AppTypography.labelSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: TextAlignOption.values.map((align) {
                      final selected = active.textAlign == align;
                      final icon = switch (align) {
                        TextAlignOption.left => Icons.format_align_left_rounded,
                        TextAlignOption.center =>
                          Icons.format_align_center_rounded,
                        TextAlignOption.right =>
                          Icons.format_align_right_rounded,
                      };
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () {
                              Haptics.selection();
                              widget.onUpdateLayer(
                                active.copyWith(textAlign: align),
                              );
                            },
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary.withValues(alpha: 0.2)
                                    : AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                              child: Icon(
                                icon,
                                size: 18,
                                color: selected
                                    ? AppColors.primaryBright
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('POSITION', style: AppTypography.labelSmall),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Haptics.light();
                        widget.onUpdateLayer(
                          active.copyWith(x: 0.5, y: 0.5, rotationDeg: 0.0),
                        );
                      },
                      icon: const Icon(Icons.center_focus_strong_rounded,
                          size: 16),
                      label: const Text('Center', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Tip: Drag text directly on the canvas to position anywhere.',
          style: AppTypography.bodySmall.copyWith(fontSize: 11),
        ),
      ],
    );
  }
}
