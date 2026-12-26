import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/data/asset_manager.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/presentation/widgets/common/color_picker_sheet.dart';

class BackgroundPanel extends StatefulWidget {
  final String projectId;
  final BackgroundConfig config;
  final AssetManager assetManager;
  final void Function(BackgroundConfig updated, {bool transient}) onUpdate;
  final VoidCallback onTransientEnd;

  const BackgroundPanel({
    super.key,
    required this.projectId,
    required this.config,
    required this.assetManager,
    required this.onUpdate,
    required this.onTransientEnd,
  });

  @override
  State<BackgroundPanel> createState() => _BackgroundPanelState();
}

class _BackgroundPanelState extends State<BackgroundPanel> {
  final _picker = ImagePicker();
  bool _picking = false;

  static const List<({String name, BackgroundConfig config})> _presets = [
    (
      name: 'Studio Noir',
      config: BackgroundConfig(
        type: BackgroundType.solid,
        solidColorValue: 0xFF0A0A0D,
      ),
    ),
    (
      name: 'Ultraviolet',
      config: BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF140F2D, 0xFF4C1D95, 0xFF09090F],
        gradientAngleDeg: 135,
      ),
    ),
    (
      name: 'Oceanic',
      config: BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF081426, 0xFF0284C7, 0xFF0A0F1A],
        gradientAngleDeg: 150,
      ),
    ),
    (
      name: 'Sunset Ember',
      config: BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF2D0A1B, 0xFFBE185D, 0xFFF59E0B],
        gradientAngleDeg: 135,
      ),
    ),
    (
      name: 'Spotlight',
      config: BackgroundConfig(
        type: BackgroundType.radialGradient,
        gradientColors: [0xFF2E1E59, 0xFF09090D],
        radialCenterX: 0.5,
        radialCenterY: 0.45,
      ),
    ),
    (
      name: 'Gallery Paper',
      config: BackgroundConfig(
        type: BackgroundType.solid,
        solidColorValue: 0xFFF4EFE6,
      ),
    ),
  ];

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2160,
        maxHeight: 2160,
      );
      if (picked == null) return;
      final savedPath = await widget.assetManager.importImageForProject(
        widget.projectId,
        picked.path,
      );
      widget.onUpdate(
        widget.config.copyWith(
          type: BackgroundType.image,
          imagePath: savedPath,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load image: $e')),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.config;
    final imageExists = bg.imagePath != null &&
        bg.imagePath!.isNotEmpty &&
        File(bg.imagePath!).existsSync();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Background Type selector
        Row(
          children: BackgroundType.values.map((t) {
            final selected = bg.type == t;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: t == BackgroundType.values.last ? 0 : 6,
                ),
                child: GestureDetector(
                  onTap: () {
                    Haptics.selection();
                    widget.onUpdate(bg.copyWith(type: t));
                  },
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.2)
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color:
                            selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      t.label,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected
                            ? AppColors.primaryBright
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Built-in Presets
        Text('STUDIO PRESETS', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _presets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final item = _presets[idx];
              final selected = bg == item.config;
              final BoxDecoration dec;
              if (item.config.type == BackgroundType.solid) {
                dec = BoxDecoration(
                  color: Color(item.config.solidColorValue),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        selected ? AppColors.primaryBright : AppColors.border,
                    width: selected ? 2 : 1,
                  ),
                );
              } else if (item.config.type == BackgroundType.radialGradient) {
                dec = BoxDecoration(
                  gradient: RadialGradient(
                    colors:
                        item.config.gradientColors.map(Color.new).toList(),
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        selected ? AppColors.primaryBright : AppColors.border,
                    width: selected ? 2 : 1,
                  ),
                );
              } else {
                dec = BoxDecoration(
                  gradient: LinearGradient(
                    colors:
                        item.config.gradientColors.map(Color.new).toList(),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        selected ? AppColors.primaryBright : AppColors.border,
                    width: selected ? 2 : 1,
                  ),
                );
              }
              return GestureDetector(
                onTap: () {
                  Haptics.selection();
                  widget.onUpdate(item.config);
                },
                child: Container(
                  width: 96,
                  decoration: dec,
                  padding: const EdgeInsets.all(6),
                  alignment: Alignment.bottomLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.name,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 9.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        if (bg.type == BackgroundType.solid) ...[
          _ColorButtonRow(
            label: 'Solid Fill Color',
            color: Color(bg.solidColorValue),
            onTap: () {
              ColorPickerSheet.show(
                context,
                initialColor: Color(bg.solidColorValue),
                title: 'Background Color',
                onLiveChanged: (c) => widget.onUpdate(
                  bg.copyWith(solidColorValue: c.toARGB32()),
                ),
              );
            },
          ),
        ] else if (bg.type == BackgroundType.linearGradient ||
            bg.type == BackgroundType.radialGradient) ...[
          Row(
            children: [
              Expanded(
                child: _ColorButtonRow(
                  label: 'Start Stop',
                  color: Color(bg.gradientColors.first),
                  onTap: () {
                    ColorPickerSheet.show(
                      context,
                      initialColor: Color(bg.gradientColors.first),
                      title: 'Gradient Start',
                      onLiveChanged: (c) {
                        final next = List<int>.from(bg.gradientColors);
                        next[0] = c.toARGB32();
                        widget.onUpdate(bg.copyWith(gradientColors: next));
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ColorButtonRow(
                  label: 'End Stop',
                  color: Color(bg.gradientColors.last),
                  onTap: () {
                    ColorPickerSheet.show(
                      context,
                      initialColor: Color(bg.gradientColors.last),
                      title: 'Gradient End',
                      onLiveChanged: (c) {
                        final next = List<int>.from(bg.gradientColors);
                        next[next.length - 1] = c.toARGB32();
                        widget.onUpdate(bg.copyWith(gradientColors: next));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (bg.type == BackgroundType.linearGradient) ...[
            Row(
              children: [
                Text('Gradient Angle', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${bg.gradientAngleDeg.round()}°',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: bg.gradientAngleDeg.clamp(0, 359),
              min: 0,
              max: 359,
              onChanged: (v) => widget.onUpdate(
                bg.copyWith(gradientAngleDeg: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
          ] else ...[
            Row(
              children: [
                Text('Focal X', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${(bg.radialCenterX * 100).round()}%',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: bg.radialCenterX,
              min: 0.0,
              max: 1.0,
              onChanged: (v) => widget.onUpdate(
                bg.copyWith(radialCenterX: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
            Row(
              children: [
                Text('Focal Y', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${(bg.radialCenterY * 100).round()}%',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: bg.radialCenterY,
              min: 0.0,
              max: 1.0,
              onChanged: (v) => widget.onUpdate(
                bg.copyWith(radialCenterY: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
          ],
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('Animate Gradient Motion', style: AppTypography.bodyMedium),
            value: bg.animatedGradient,
            onChanged: (v) => widget.onUpdate(bg.copyWith(animatedGradient: v)),
          ),
          if (bg.animatedGradient) ...[
            Row(
              children: [
                Text('Gradient Speed', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${bg.gradientSpeed.toStringAsFixed(1)}×',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: bg.gradientSpeed,
              min: 0.2,
              max: 3.0,
              onChanged: (v) => widget.onUpdate(
                bg.copyWith(gradientSpeed: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
          ],
        ] else if (bg.type == BackgroundType.image) ...[
          ElevatedButton.icon(
            onPressed: _picking ? null : _pickImage,
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: Text(
              _picking
                  ? 'Importing...'
                  : (imageExists ? 'Change Background Image' : 'Pick From Gallery'),
            ),
          ),
          if (bg.imagePath != null && !imageExists) ...[
            const SizedBox(height: 8),
            Text(
              'Previously imported image file was not found. Pick a new image.',
              style: AppTypography.bodySmall.copyWith(color: AppColors.warning),
            ),
          ],
          if (imageExists) ...[
            const SizedBox(height: 14),
            Row(
              children: ImageFitMode.values.map((mode) {
                final selected = bg.imageFit == mode;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: mode == ImageFitMode.values.last ? 0 : 8,
                    ),
                    child: ChoiceChip(
                      label: Text('Image ${mode.label}'),
                      selected: selected,
                      onSelected: (_) {
                        Haptics.selection();
                        widget.onUpdate(bg.copyWith(imageFit: mode));
                      },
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
            const SizedBox(height: 10),
            Row(
              children: [
                Text('Crop / Zoom', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${bg.imageScale.toStringAsFixed(2)}×',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: bg.imageScale,
              min: 0.8,
              max: 2.5,
              onChanged: (v) => widget.onUpdate(
                bg.copyWith(imageScale: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
            Row(
              children: [
                Text('Darken Overlay', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${(bg.overlayOpacity * 100).round()}%',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: bg.overlayOpacity,
              min: 0.0,
              max: 0.85,
              onChanged: (v) => widget.onUpdate(
                bg.copyWith(overlayOpacity: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
          ],
        ],
        const Divider(height: 22),
        Text('PATTERN / TEXTURE OVERLAY', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: BackgroundPatternType.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final pt = BackgroundPatternType.values[idx];
              final sel = bg.patternType == pt;
              return ChoiceChip(
                label: Text(pt.label),
                selected: sel,
                onSelected: (_) {
                  Haptics.selection();
                  widget.onUpdate(bg.copyWith(patternType: pt));
                },
                selectedColor: AppColors.primary.withValues(alpha: 0.2),
                backgroundColor: AppColors.surfaceElevated,
              );
            },
          ),
        ),
        if (bg.patternType != BackgroundPatternType.none) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Text('Pattern Opacity', style: AppTypography.bodySmall),
              const Spacer(),
              Text(
                '${(bg.patternOpacity * 100).round()}%',
                style: AppTypography.numericMono,
              ),
            ],
          ),
          Slider(
            value: bg.patternOpacity,
            min: 0.02,
            max: 0.7,
            onChanged: (v) => widget.onUpdate(
              bg.copyWith(patternOpacity: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
        ],
      ],
    );
  }
}

class _ColorButtonRow extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ColorButtonRow({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppTypography.bodyMedium.copyWith(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
