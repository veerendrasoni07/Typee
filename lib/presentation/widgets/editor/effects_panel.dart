import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/effect_item.dart';
import 'package:typemotion/presentation/widgets/common/color_picker_sheet.dart';

class EffectsPanel extends StatelessWidget {
  final List<EffectItem> effects;
  final ValueChanged<EffectType> onAddEffect;
  final void Function(EffectItem updated, {bool transient}) onUpdateEffect;
  final VoidCallback onTransientEnd;
  final ValueChanged<String> onRemoveEffect;

  const EffectsPanel({
    super.key,
    required this.effects,
    required this.onAddEffect,
    required this.onUpdateEffect,
    required this.onTransientEnd,
    required this.onRemoveEffect,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text('ADD EFFECT', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: EffectType.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final type = EffectType.values[idx];
              return ActionChip(
                avatar: const Icon(Icons.auto_fix_high_rounded, size: 15),
                label: Text(type.label),
                backgroundColor: AppColors.surfaceElevated,
                side: const BorderSide(color: AppColors.border),
                onPressed: () {
                  Haptics.light();
                  onAddEffect(type);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (effects.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'No effects stacked on this layer. Tap any effect above (Blur, Glow, RGB Split, Glitch, Motion Trails, Distortion, etc.).',
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
          )
        else
          ...effects.map((fx) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Switch(
                        value: fx.enabled,
                        onChanged: (v) =>
                            onUpdateEffect(fx.copyWith(enabled: v)),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(fx.type.label, style: AppTypography.headingSmall),
                      ),
                      IconButton(
                        tooltip: 'Remove Effect',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                        onPressed: () => onRemoveEffect(fx.id),
                      ),
                    ],
                  ),
                  if (fx.enabled) ...[
                    Row(
                      children: [
                        Text('Intensity', style: AppTypography.bodySmall),
                        const Spacer(),
                        Text(
                          '${(fx.intensity * 100).round()}%',
                          style: AppTypography.numericMono,
                        ),
                      ],
                    ),
                    Slider(
                      value: fx.intensity,
                      min: 0.05,
                      max: 2.0,
                      onChanged: (v) => onUpdateEffect(
                        fx.copyWith(intensity: v),
                        transient: true,
                      ),
                      onChangeEnd: (_) => onTransientEnd(),
                    ),
                    Row(
                      children: [
                        Text('Radius / Spread', style: AppTypography.bodySmall),
                        const Spacer(),
                        Text(
                          '${fx.radius.round()} px',
                          style: AppTypography.numericMono,
                        ),
                      ],
                    ),
                    Slider(
                      value: fx.radius,
                      min: 0.0,
                      max: 50.0,
                      onChanged: (v) => onUpdateEffect(
                        fx.copyWith(radius: v),
                        transient: true,
                      ),
                      onChangeEnd: (_) => onTransientEnd(),
                    ),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => ColorPickerSheet.show(
                            context,
                            initialColor: Color(fx.colorValue),
                            title: '${fx.type.label} Color',
                            onLiveChanged: (c) => onUpdateEffect(
                              fx.copyWith(colorValue: c.toARGB32()),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: Color(fx.colorValue),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white24),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text('Color', style: AppTypography.bodySmall),
                            ],
                          ),
                        ),
                        const Spacer(),
                        FilterChip(
                          label: const Text('Animate'),
                          selected: fx.animated,
                          onSelected: (v) =>
                              onUpdateEffect(fx.copyWith(animated: v)),
                          selectedColor:
                              AppColors.primary.withValues(alpha: 0.22),
                          backgroundColor: AppColors.surface,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }
}
