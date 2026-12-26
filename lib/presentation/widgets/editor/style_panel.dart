import 'package:flutter/material.dart';
import 'package:typemotion/core/constants/font_catalog.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/presentation/widgets/common/color_picker_sheet.dart';

class StylePanel extends StatefulWidget {
  final TextLayer layer;
  final void Function(TextLayer updated, {bool transient}) onUpdate;
  final VoidCallback onTransientEnd;

  const StylePanel({
    super.key,
    required this.layer,
    required this.onUpdate,
    required this.onTransientEnd,
  });

  @override
  State<StylePanel> createState() => _StylePanelState();
}

class _StylePanelState extends State<StylePanel> {
  FontCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final layer = widget.layer;
    final resolvedFont = FontCatalog.resolve(layer.fontFamily);
    final fonts = _selectedCategory == null
        ? FontCatalog.all
        : FontCatalog.byCategory(_selectedCategory!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text('FONT FAMILY', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _CatPill(
                label: 'All',
                selected: _selectedCategory == null,
                onTap: () => setState(() => _selectedCategory = null),
              ),
              ...FontCategory.values.map(
                (cat) => _CatPill(
                  label: cat.label,
                  selected: _selectedCategory == cat,
                  onTap: () => setState(() => _selectedCategory = cat),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: fonts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final f = fonts[idx];
              final selected = f.family == layer.fontFamily;
              return GestureDetector(
                onTap: () {
                  Haptics.selection();
                  widget.onUpdate(layer.copyWith(fontFamily: f.family));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.2)
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    f.displayName,
                    style: FontCatalog.buildTextStyle(
                      family: f.family,
                      fontSize: 15,
                      weightValue: 600,
                      color: selected
                          ? AppColors.primaryBright
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Font Weight & Italic
        if (resolvedFont.supportedWeights.length > 1 ||
            resolvedFont.supportsItalic) ...[
          Row(
            children: [
              Text('WEIGHT & STYLE', style: AppTypography.labelSmall),
              const Spacer(),
              if (resolvedFont.supportsItalic)
                FilterChip(
                  label: const Text('Italic'),
                  selected: layer.italic,
                  onSelected: (v) {
                    Haptics.selection();
                    widget.onUpdate(layer.copyWith(italic: v));
                  },
                  selectedColor: AppColors.primary.withValues(alpha: 0.22),
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(
                    color:
                        layer.italic ? AppColors.primary : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (resolvedFont.supportedWeights.length > 1)
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: resolvedFont.supportedWeights.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, idx) {
                  final w = resolvedFont.supportedWeights[idx];
                  final selected = layer.fontWeight == w;
                  return ChoiceChip(
                    label: Text('$w'),
                    selected: selected,
                    onSelected: (_) {
                      Haptics.selection();
                      widget.onUpdate(layer.copyWith(fontWeight: w));
                    },
                    selectedColor: AppColors.primary.withValues(alpha: 0.22),
                    backgroundColor: AppColors.surfaceElevated,
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                    labelStyle: AppTypography.numericMono.copyWith(
                      fontSize: 11,
                      color: selected
                          ? AppColors.primaryBright
                          : AppColors.textSecondary,
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 14),
        ],

        // Color & Opacity
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () {
                  ColorPickerSheet.show(
                    context,
                    initialColor: Color(layer.colorValue),
                    title: 'Text Color',
                    onLiveChanged: (c) => widget.onUpdate(
                      layer.copyWith(colorValue: c.toARGB32()),
                    ),
                  );
                },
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
                          color: Color(layer.colorValue),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('Text Color', style: AppTypography.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        _SliderRow(
          label: 'Font Size',
          value: layer.fontSize,
          min: 24,
          max: 220,
          display: '${layer.fontSize.round()} pt',
          onChanged: (v) =>
              widget.onUpdate(layer.copyWith(fontSize: v), transient: true),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _SliderRow(
          label: 'Letter Spacing',
          value: layer.letterSpacing,
          min: -6,
          max: 28,
          display: layer.letterSpacing.toStringAsFixed(1),
          onChanged: (v) => widget.onUpdate(
            layer.copyWith(letterSpacing: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _SliderRow(
          label: 'Line Height',
          value: layer.lineHeight,
          min: 0.85,
          max: 2.0,
          display: '${layer.lineHeight.toStringAsFixed(2)}×',
          onChanged: (v) =>
              widget.onUpdate(layer.copyWith(lineHeight: v), transient: true),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _SliderRow(
          label: 'Opacity',
          value: layer.opacity,
          min: 0.05,
          max: 1.0,
          display: '${(layer.opacity * 100).round()}%',
          onChanged: (v) =>
              widget.onUpdate(layer.copyWith(opacity: v), transient: true),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _SliderRow(
          label: 'Rotation',
          value: layer.rotationDeg,
          min: -90,
          max: 90,
          display: '${layer.rotationDeg.round()}°',
          onChanged: (v) =>
              widget.onUpdate(layer.copyWith(rotationDeg: v), transient: true),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),

        const Divider(height: 24),
        Row(
          children: [
            Text('DROP SHADOW', style: AppTypography.labelSmall),
            const Spacer(),
            Switch(
              value: layer.shadowEnabled,
              onChanged: (v) =>
                  widget.onUpdate(layer.copyWith(shadowEnabled: v)),
            ),
          ],
        ),
        if (layer.shadowEnabled) ...[
          _SliderRow(
            label: 'Shadow Blur',
            value: layer.shadowBlur,
            min: 0,
            max: 48,
            display: '${layer.shadowBlur.round()} px',
            onChanged: (v) => widget.onUpdate(
              layer.copyWith(shadowBlur: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
          _SliderRow(
            label: 'Shadow Y Offset',
            value: layer.shadowOffsetY,
            min: -30,
            max: 40,
            display: '${layer.shadowOffsetY.round()} px',
            onChanged: (v) => widget.onUpdate(
              layer.copyWith(shadowOffsetY: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
        ],

        const Divider(height: 20),
        Row(
          children: [
            Text('OUTLINE STROKE', style: AppTypography.labelSmall),
            const Spacer(),
            Switch(
              value: layer.strokeEnabled,
              onChanged: (v) =>
                  widget.onUpdate(layer.copyWith(strokeEnabled: v)),
            ),
          ],
        ),
        if (layer.strokeEnabled) ...[
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  ColorPickerSheet.show(
                    context,
                    initialColor: Color(layer.strokeColorValue),
                    title: 'Stroke Color',
                    onLiveChanged: (c) => widget.onUpdate(
                      layer.copyWith(strokeColorValue: c.toARGB32()),
                    ),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Color(layer.strokeColorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Stroke Color', style: AppTypography.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SliderRow(
            label: 'Stroke Width',
            value: layer.strokeWidth,
            min: 0.5,
            max: 16,
            display: '${layer.strokeWidth.toStringAsFixed(1)} px',
            onChanged: (v) => widget.onUpdate(
              layer.copyWith(strokeWidth: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
        ],

        const Divider(height: 20),
        _SliderRow(
          label: 'Word Spacing',
          value: layer.wordSpacing,
          min: -6,
          max: 32,
          display: layer.wordSpacing.toStringAsFixed(1),
          onChanged: (v) =>
              widget.onUpdate(layer.copyWith(wordSpacing: v), transient: true),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),

        const Divider(height: 20),
        Row(
          children: [
            Text('GRADIENT TEXT', style: AppTypography.labelSmall),
            const Spacer(),
            Switch(
              value: layer.gradientEnabled,
              onChanged: (v) =>
                  widget.onUpdate(layer.copyWith(gradientEnabled: v)),
            ),
          ],
        ),
        if (layer.gradientEnabled) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => ColorPickerSheet.show(
                    context,
                    initialColor: Color(layer.gradientColors.first),
                    title: 'Text Gradient Start',
                    onLiveChanged: (c) {
                      final next = List<int>.from(layer.gradientColors);
                      next[0] = c.toARGB32();
                      widget.onUpdate(layer.copyWith(gradientColors: next));
                    },
                  ),
                  child: const Text('Stop 1'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => ColorPickerSheet.show(
                    context,
                    initialColor: Color(layer.gradientColors.last),
                    title: 'Text Gradient End',
                    onLiveChanged: (c) {
                      final next = List<int>.from(layer.gradientColors);
                      next[next.length - 1] = c.toARGB32();
                      widget.onUpdate(layer.copyWith(gradientColors: next));
                    },
                  ),
                  child: const Text('Stop 2'),
                ),
              ),
            ],
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('Animate Gradient Shift', style: AppTypography.bodySmall),
            value: layer.gradientAnimated,
            onChanged: (v) =>
                widget.onUpdate(layer.copyWith(gradientAnimated: v)),
          ),
        ],

        const Divider(height: 20),
        Row(
          children: [
            Text('BACKGROUND PILL', style: AppTypography.labelSmall),
            const Spacer(),
            Switch(
              value: layer.bgEnabled,
              onChanged: (v) => widget.onUpdate(layer.copyWith(bgEnabled: v)),
            ),
          ],
        ),
        if (layer.bgEnabled) ...[
          OutlinedButton(
            onPressed: () => ColorPickerSheet.show(
              context,
              initialColor: Color(layer.bgColorValue),
              title: 'Text Background Color',
              onLiveChanged: (c) => widget.onUpdate(
                layer.copyWith(bgColorValue: c.toARGB32()),
              ),
            ),
            child: const Text('Pill Color'),
          ),
          _SliderRow(
            label: 'Pill Padding',
            value: layer.bgPadding,
            min: 6,
            max: 64,
            display: '${layer.bgPadding.round()} px',
            onChanged: (v) =>
                widget.onUpdate(layer.copyWith(bgPadding: v), transient: true),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
        ],

        const Divider(height: 20),
        Row(
          children: [
            Text('2.5D EXTRUSION', style: AppTypography.labelSmall),
            const Spacer(),
            Switch(
              value: layer.extrusionEnabled,
              onChanged: (v) =>
                  widget.onUpdate(layer.copyWith(extrusionEnabled: v)),
            ),
          ],
        ),
        if (layer.extrusionEnabled) ...[
          _SliderRow(
            label: 'Extrusion Depth',
            value: layer.extrusionDepth,
            min: 1,
            max: 24,
            display: '${layer.extrusionDepth.round()} px',
            onChanged: (v) => widget.onUpdate(
              layer.copyWith(extrusionDepth: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
          _SliderRow(
            label: 'Lighting Angle',
            value: layer.extrusionAngleDeg,
            min: 0,
            max: 359,
            display: '${layer.extrusionAngleDeg.round()}°',
            onChanged: (v) => widget.onUpdate(
              layer.copyWith(extrusionAngleDeg: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
        ],

        const Divider(height: 20),
        Text('TEXT ON PATH', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: TextPathMode.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final m = TextPathMode.values[idx];
              final sel = layer.pathMode == m;
              return ChoiceChip(
                label: Text(m.label),
                selected: sel,
                onSelected: (_) =>
                    widget.onUpdate(layer.copyWith(pathMode: m)),
                selectedColor: AppColors.primary.withValues(alpha: 0.2),
                backgroundColor: AppColors.surfaceElevated,
              );
            },
          ),
        ),
        if (layer.pathMode != TextPathMode.none)
          _SliderRow(
            label: 'Path Curvature',
            value: layer.pathCurvature,
            min: -1.0,
            max: 1.0,
            display: layer.pathCurvature.toStringAsFixed(2),
            onChanged: (v) => widget.onUpdate(
              layer.copyWith(pathCurvature: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),

        const Divider(height: 20),
        Text('STAGGER SCOPE & SEQUENCE', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<StaggerScope>(
                initialValue: layer.staggerScope,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Unit',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                dropdownColor: AppColors.surfaceElevated,
                items: StaggerScope.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (s) {
                  if (s != null) {
                    widget.onUpdate(layer.copyWith(staggerScope: s));
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<StaggerSequence>(
                initialValue: layer.staggerSequence,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Order',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                dropdownColor: AppColors.surfaceElevated,
                items: StaggerSequence.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (s) {
                  if (s != null) {
                    widget.onUpdate(layer.copyWith(staggerSequence: s));
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CatPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CatPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () {
          Haptics.selection();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.2)
                : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: selected
                  ? AppColors.primaryBright
                  : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.display,
    required this.onChanged,
    required this.onChangeEnd,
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
          onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }
}
