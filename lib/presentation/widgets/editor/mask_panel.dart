import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/models/mask_config.dart';

class MaskPanel extends StatelessWidget {
  final String projectId;
  final MaskConfig mask;
  final AssetManager assetManager;
  final void Function(MaskConfig updated, {bool transient}) onUpdate;
  final VoidCallback onTransientEnd;

  const MaskPanel({
    super.key,
    required this.projectId,
    required this.mask,
    required this.assetManager,
    required this.onUpdate,
    required this.onTransientEnd,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text('MASK SHAPE', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: MaskShapeType.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final t = MaskShapeType.values[idx];
              final selected = mask.type == t;
              return ChoiceChip(
                label: Text(t.label),
                selected: selected,
                onSelected: (_) {
                  Haptics.selection();
                  onUpdate(mask.copyWith(type: t));
                },
                selectedColor: AppColors.primary.withValues(alpha: 0.22),
                backgroundColor: AppColors.surfaceElevated,
                side: BorderSide(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              );
            },
          ),
        ),
        if (mask.type == MaskShapeType.none) ...[
          const SizedBox(height: 20),
          Text(
            'Select a mask shape above to clip or reveal this layer with feathering and keyframeable progress.',
            style: AppTypography.bodySmall,
          ),
        ] else ...[
          const SizedBox(height: 12),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('Invert Mask', style: AppTypography.bodyMedium),
            value: mask.inverted,
            onChanged: (v) => onUpdate(mask.copyWith(inverted: v)),
          ),
          if (mask.type == MaskShapeType.textMask) ...[
            TextFormField(
              initialValue: mask.maskText,
              decoration: const InputDecoration(labelText: 'Mask Text'),
              onChanged: (v) => onUpdate(mask.copyWith(maskText: v)),
            ),
            const SizedBox(height: 10),
          ],
          if (mask.type == MaskShapeType.imageMask) ...[
            ElevatedButton.icon(
              onPressed: () async {
                final picked = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 1080,
                  maxHeight: 1080,
                );
                if (picked == null) return;
                final saved = await assetManager.importImageForProject(
                  projectId,
                  picked.path,
                  prefix: 'mask',
                );
                onUpdate(mask.copyWith(maskImagePath: saved));
              },
              icon: const Icon(Icons.image_outlined, size: 18),
              label: const Text('Pick Mask Image'),
            ),
            const SizedBox(height: 10),
          ],
          _MaskSlider(
            label: 'Reveal Progress',
            value: mask.progress,
            min: 0.0,
            max: 1.0,
            display: '${(mask.progress * 100).round()}%',
            onChanged: (v) =>
                onUpdate(mask.copyWith(progress: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
          _MaskSlider(
            label: 'Feather Blur',
            value: mask.feather,
            min: 0.0,
            max: 40.0,
            display: '${mask.feather.round()} px',
            onChanged: (v) =>
                onUpdate(mask.copyWith(feather: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
          _MaskSlider(
            label: 'Mask Width',
            value: mask.width,
            min: 0.1,
            max: 1.4,
            display: '${(mask.width * 100).round()}%',
            onChanged: (v) =>
                onUpdate(mask.copyWith(width: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
          _MaskSlider(
            label: 'Mask Height',
            value: mask.height,
            min: 0.1,
            max: 1.4,
            display: '${(mask.height * 100).round()}%',
            onChanged: (v) =>
                onUpdate(mask.copyWith(height: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
          _MaskSlider(
            label: 'Center X',
            value: mask.x,
            min: 0.0,
            max: 1.0,
            display: '${(mask.x * 100).round()}%',
            onChanged: (v) => onUpdate(mask.copyWith(x: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
          _MaskSlider(
            label: 'Center Y',
            value: mask.y,
            min: 0.0,
            max: 1.0,
            display: '${(mask.y * 100).round()}%',
            onChanged: (v) => onUpdate(mask.copyWith(y: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
        ],
      ],
    );
  }
}

class _MaskSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onEnd;

  const _MaskSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.display,
    required this.onChanged,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(label, style: AppTypography.bodySmall),
            const Spacer(),
            Text(display, style: AppTypography.numericMono),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
          onChangeEnd: onEnd,
        ),
      ],
    );
  }
}
