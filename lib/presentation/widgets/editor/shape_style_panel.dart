import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/engine/svg_validator.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/presentation/widgets/common/color_picker_sheet.dart';

class NodeInspectorPanel extends StatelessWidget {
  final String projectId;
  final CompositionLayer node;
  final AssetManager assetManager;
  final void Function(CompositionLayer updated, {bool transient}) onUpdate;
  final VoidCallback onTransientEnd;

  const NodeInspectorPanel({
    super.key,
    required this.projectId,
    required this.node,
    required this.assetManager,
    required this.onUpdate,
    required this.onTransientEnd,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (node.type == LayerType.shape && node.shapeData != null)
          ..._buildShapeControls(context, node.shapeData!),
        if (node.type == LayerType.image && node.imageData != null)
          ..._buildImageControls(context, node.imageData!),
        if (node.type == LayerType.svg && node.svgData != null)
          ..._buildSvgControls(context, node.svgData!),
        if (node.type == LayerType.group) ...[
          Text('GROUP TRANSFORM', style: AppTypography.labelSmall),
          const SizedBox(height: 6),
          Text(
            'Child layers assigned to this group inherit its position, scale, rotation, and opacity.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 12),
        ],
        const Divider(height: 22),
        Text('TRANSFORM', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        if (node.type != LayerType.group) ...[
          _Slider(
            label: 'Width',
            value: node.width,
            min: 0.06,
            max: 1.2,
            display: '${(node.width * 100).round()}%',
            onChanged: (v) =>
                onUpdate(node.copyWith(width: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
          _Slider(
            label: 'Height',
            value: node.height,
            min: 0.04,
            max: 1.2,
            display: '${(node.height * 100).round()}%',
            onChanged: (v) =>
                onUpdate(node.copyWith(height: v), transient: true),
            onEnd: (_) => onTransientEnd(),
          ),
        ],
        _Slider(
          label: 'Scale X',
          value: node.scaleX,
          min: 0.1,
          max: 3.0,
          display: '${node.scaleX.toStringAsFixed(2)}×',
          onChanged: (v) => onUpdate(node.copyWith(scaleX: v), transient: true),
          onEnd: (_) => onTransientEnd(),
        ),
        _Slider(
          label: 'Scale Y',
          value: node.scaleY,
          min: 0.1,
          max: 3.0,
          display: '${node.scaleY.toStringAsFixed(2)}×',
          onChanged: (v) => onUpdate(node.copyWith(scaleY: v), transient: true),
          onEnd: (_) => onTransientEnd(),
        ),
        _Slider(
          label: 'Rotation',
          value: node.rotationDeg,
          min: -180,
          max: 180,
          display: '${node.rotationDeg.round()}°',
          onChanged: (v) =>
              onUpdate(node.copyWith(rotationDeg: v), transient: true),
          onEnd: (_) => onTransientEnd(),
        ),
        _Slider(
          label: 'Opacity',
          value: node.opacity,
          min: 0.0,
          max: 1.0,
          display: '${(node.opacity * 100).round()}%',
          onChanged: (v) =>
              onUpdate(node.copyWith(opacity: v), transient: true),
          onEnd: (_) => onTransientEnd(),
        ),
      ],
    );
  }

  List<Widget> _buildShapeControls(BuildContext context, ShapeLayerData shape) {
    return [
      Text('SHAPE GEOMETRY', style: AppTypography.labelSmall),
      const SizedBox(height: 8),
      SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: ShapeKind.values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, idx) {
            final k = ShapeKind.values[idx];
            final selected = shape.kind == k;
            return ChoiceChip(
              label: Text(k.label),
              selected: selected,
              onSelected: (_) {
                Haptics.selection();
                onUpdate(node.copyWith(shapeData: shape.copyWith(kind: k)));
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
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: _ColorBtn(
              label: 'Fill',
              color: Color(shape.fillColorValue),
              onTap: () => ColorPickerSheet.show(
                context,
                initialColor: Color(shape.fillColorValue),
                title: 'Shape Fill',
                onLiveChanged: (c) => onUpdate(
                  node.copyWith(
                    shapeData: shape.copyWith(fillColorValue: c.toARGB32()),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('Gradient', style: AppTypography.bodySmall),
              value: shape.gradientEnabled,
              onChanged: (v) => onUpdate(
                node.copyWith(shapeData: shape.copyWith(gradientEnabled: v)),
              ),
            ),
          ),
        ],
      ),
      if (shape.gradientEnabled) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ColorBtn(
                label: 'Stop 1',
                color: Color(shape.gradientColors.first),
                onTap: () => ColorPickerSheet.show(
                  context,
                  initialColor: Color(shape.gradientColors.first),
                  title: 'Gradient Stop 1',
                  onLiveChanged: (c) {
                    final next = List<int>.from(shape.gradientColors);
                    next[0] = c.toARGB32();
                    onUpdate(
                      node.copyWith(
                        shapeData: shape.copyWith(gradientColors: next),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ColorBtn(
                label: 'Stop 2',
                color: Color(shape.gradientColors.last),
                onTap: () => ColorPickerSheet.show(
                  context,
                  initialColor: Color(shape.gradientColors.last),
                  title: 'Gradient Stop 2',
                  onLiveChanged: (c) {
                    final next = List<int>.from(shape.gradientColors);
                    next[next.length - 1] = c.toARGB32();
                    onUpdate(
                      node.copyWith(
                        shapeData: shape.copyWith(gradientColors: next),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ],
      if (shape.kind == ShapeKind.roundedRect)
        _Slider(
          label: 'Corner Radius',
          value: shape.cornerRadius,
          min: 0,
          max: 160,
          display: '${shape.cornerRadius.round()} px',
          onChanged: (v) => onUpdate(
            node.copyWith(shapeData: shape.copyWith(cornerRadius: v)),
            transient: true,
          ),
          onEnd: (_) => onTransientEnd(),
        ),
      if (shape.kind == ShapeKind.polygon || shape.kind == ShapeKind.star)
        _Slider(
          label: shape.kind == ShapeKind.star ? 'Points' : 'Sides',
          value: shape.sides.toDouble(),
          min: 3,
          max: 12,
          display: '${shape.sides}',
          onChanged: (v) => onUpdate(
            node.copyWith(shapeData: shape.copyWith(sides: v.round())),
            transient: true,
          ),
          onEnd: (_) => onTransientEnd(),
        ),
      SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text('Outline Stroke', style: AppTypography.bodyMedium),
        value: shape.strokeEnabled,
        onChanged: (v) => onUpdate(
          node.copyWith(shapeData: shape.copyWith(strokeEnabled: v)),
        ),
      ),
      if (shape.strokeEnabled) ...[
        _ColorBtn(
          label: 'Stroke Color',
          color: Color(shape.strokeColorValue),
          onTap: () => ColorPickerSheet.show(
            context,
            initialColor: Color(shape.strokeColorValue),
            title: 'Stroke Color',
            onLiveChanged: (c) => onUpdate(
              node.copyWith(
                shapeData: shape.copyWith(strokeColorValue: c.toARGB32()),
              ),
            ),
          ),
        ),
        _Slider(
          label: 'Stroke Width',
          value: shape.strokeWidth,
          min: 1,
          max: 24,
          display: '${shape.strokeWidth.round()} px',
          onChanged: (v) => onUpdate(
            node.copyWith(shapeData: shape.copyWith(strokeWidth: v)),
            transient: true,
          ),
          onEnd: (_) => onTransientEnd(),
        ),
      ],
    ];
  }

  List<Widget> _buildImageControls(BuildContext context, ImageLayerData img) {
    return [
      Text('IMAGE LAYER', style: AppTypography.labelSmall),
      const SizedBox(height: 8),
      ElevatedButton.icon(
        onPressed: () async {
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
          onUpdate(
            node.copyWith(imageData: img.copyWith(imagePath: saved)),
          );
        },
        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
        label: const Text('Replace Image'),
      ),
      const SizedBox(height: 10),
      Row(
        children: ImageFitMode.values.map((m) {
          final selected = img.fitMode == m;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: m == ImageFitMode.values.last ? 0 : 8,
              ),
              child: ChoiceChip(
                label: Center(child: Text(m.label)),
                selected: selected,
                onSelected: (_) => onUpdate(
                  node.copyWith(imageData: img.copyWith(fitMode: m)),
                ),
                selectedColor: AppColors.primary.withValues(alpha: 0.2),
                backgroundColor: AppColors.surfaceElevated,
                side: BorderSide(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
            ),
          );
        }).toList(),
      ),
      _Slider(
        label: 'Corner Radius',
        value: img.cornerRadius,
        min: 0,
        max: 140,
        display: '${img.cornerRadius.round()} px',
        onChanged: (v) => onUpdate(
          node.copyWith(imageData: img.copyWith(cornerRadius: v)),
          transient: true,
        ),
        onEnd: (_) => onTransientEnd(),
      ),
      _Slider(
        label: 'Crop Horizontal',
        value: img.cropLeft,
        min: 0,
        max: 0.4,
        display: '${(img.cropLeft * 100).round()}%',
        onChanged: (v) => onUpdate(
          node.copyWith(
            imageData: img.copyWith(cropLeft: v, cropRight: 1.0 - v),
          ),
          transient: true,
        ),
        onEnd: (_) => onTransientEnd(),
      ),
      _Slider(
        label: 'Tint Overlay',
        value: img.tintOpacity,
        min: 0,
        max: 0.85,
        display: '${(img.tintOpacity * 100).round()}%',
        onChanged: (v) => onUpdate(
          node.copyWith(imageData: img.copyWith(tintOpacity: v)),
          transient: true,
        ),
        onEnd: (_) => onTransientEnd(),
      ),
    ];
  }

  List<Widget> _buildSvgControls(BuildContext context, SvgLayerData svg) {
    return [
      Text('VECTOR / SVG ASSET', style: AppTypography.labelSmall),
      const SizedBox(height: 8),
      SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: SvgValidator.builtins.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, idx) {
            final preset = SvgValidator.builtins[idx];
            final selected =
                svg.assetPath == null && svg.builtinId == preset.id;
            return ChoiceChip(
              label: Text(preset.name),
              selected: selected,
              onSelected: (_) => onUpdate(
                node.copyWith(
                  name: preset.name,
                  svgData: SvgLayerData(
                    builtinId: preset.id,
                    tintEnabled: svg.tintEnabled,
                    tintColorValue: svg.tintColorValue,
                  ),
                ),
              ),
              selectedColor: AppColors.primary.withValues(alpha: 0.2),
              backgroundColor: AppColors.surfaceElevated,
              side: BorderSide(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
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
            onUpdate(
              node.copyWith(
                name: picked.name,
                svgData: svg.copyWith(
                  assetPath: imported.path,
                  svgContent: imported.sanitizedSvg,
                ),
              ),
            );
          } catch (e) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('SVG rejected: $e')),
            );
          }
        },
        icon: const Icon(Icons.upload_file_outlined, size: 18),
        label: const Text('Import Custom .SVG'),
      ),
      SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text('Override Vector Color', style: AppTypography.bodyMedium),
        value: svg.tintEnabled,
        onChanged: (v) => onUpdate(
          node.copyWith(svgData: svg.copyWith(tintEnabled: v)),
        ),
      ),
      if (svg.tintEnabled)
        _ColorBtn(
          label: 'Vector Tint',
          color: Color(svg.tintColorValue),
          onTap: () => ColorPickerSheet.show(
            context,
            initialColor: Color(svg.tintColorValue),
            title: 'SVG Tint Color',
            onLiveChanged: (c) => onUpdate(
              node.copyWith(
                svgData: svg.copyWith(tintColorValue: c.toARGB32()),
              ),
            ),
          ),
        ),
    ];
  }
}

class _ColorBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ColorBtn({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: AppTypography.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onEnd;

  const _Slider({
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
