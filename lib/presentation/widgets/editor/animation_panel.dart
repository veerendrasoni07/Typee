import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/engine/animation_engine.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/presentation/widgets/editor/keyframes_and_curve_panel.dart';
import 'package:typemotion/presentation/widgets/editor/preset_mini_preview.dart';

class AnimationPanel extends StatefulWidget {
  final CompositionLayer node;
  final double currentTimeSec;
  final Keyframe? copiedKeyframe;
  final void Function(AnimationConfig updated, {bool transient}) onUpdate;
  final ValueChanged<CompositionLayer> onUpdateNode;
  final void Function(AnimatableProperty prop, Keyframe kf) onUpsertKeyframe;
  final void Function(AnimatableProperty prop, String kfId) onRemoveKeyframe;
  final ValueChanged<Keyframe> onCopyKeyframe;
  final void Function(AnimatableProperty prop, double timeSec) onPasteKeyframe;
  final ValueChanged<double> onSeek;
  final VoidCallback onTransientEnd;
  final VoidCallback onPreviewRestart;

  const AnimationPanel({
    super.key,
    required this.node,
    required this.currentTimeSec,
    required this.copiedKeyframe,
    required this.onUpdate,
    required this.onUpdateNode,
    required this.onUpsertKeyframe,
    required this.onRemoveKeyframe,
    required this.onCopyKeyframe,
    required this.onPasteKeyframe,
    required this.onSeek,
    required this.onTransientEnd,
    required this.onPreviewRestart,
  });

  @override
  State<AnimationPanel> createState() => _AnimationPanelState();
}

class _AnimationPanelState extends State<AnimationPanel> {
  bool _keyframeMode = false;
  AnimationCategory _selectedCategory = AnimationCategory.entrance;
  bool _showMiniPreview = false;

  AnimationConfig get _config => widget.node.animation;

  List<AnimationPresetMeta> get _presetsForCategory {
    switch (_selectedCategory) {
      case AnimationCategory.entrance:
        return AnimationPresetRegistry.entrancePresets;
      case AnimationCategory.advanced:
        return AnimationPresetRegistry.advancedPresets;
      case AnimationCategory.continuous:
        return AnimationPresetRegistry.continuousPresets;
      case AnimationCategory.exit:
        return AnimationPresetRegistry.exitPresets;
    }
  }

  String get _activeIdForCategory {
    switch (_selectedCategory) {
      case AnimationCategory.entrance:
      case AnimationCategory.advanced:
        return _config.entranceId;
      case AnimationCategory.continuous:
        return _config.continuousId;
      case AnimationCategory.exit:
        return _config.exitId;
    }
  }

  void _selectPreset(AnimationPresetMeta preset) {
    Haptics.selection();
    switch (_selectedCategory) {
      case AnimationCategory.entrance:
      case AnimationCategory.advanced:
        widget.onUpdate(_config.copyWith(entranceId: preset.id));
      case AnimationCategory.continuous:
        widget.onUpdate(_config.copyWith(continuousId: preset.id));
      case AnimationCategory.exit:
        widget.onUpdate(_config.copyWith(exitId: preset.id));
    }
    widget.onPreviewRestart();
  }

  @override
  Widget build(BuildContext context) {
    final presets = _presetsForCategory;
    final activeId = _activeIdForCategory;
    final activeMeta = AnimationPresetRegistry.findById(activeId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        // Presets vs Keyframes & Path mode switcher
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Motion Presets')),
                selected: !_keyframeMode,
                onSelected: (_) => setState(() => _keyframeMode = false),
                selectedColor: AppColors.primary.withValues(alpha: 0.22),
                backgroundColor: AppColors.surfaceElevated,
                side: BorderSide(
                  color: !_keyframeMode ? AppColors.primary : AppColors.border,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Keyframes & Path')),
                selected: _keyframeMode,
                onSelected: (_) => setState(() => _keyframeMode = true),
                selectedColor: AppColors.primary.withValues(alpha: 0.22),
                backgroundColor: AppColors.surfaceElevated,
                side: BorderSide(
                  color: _keyframeMode ? AppColors.primary : AppColors.border,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_keyframeMode)
          KeyframesAndCurvePanel(
            node: widget.node,
            currentTimeSec: widget.currentTimeSec,
            copiedKeyframe: widget.copiedKeyframe,
            onUpdateNode: widget.onUpdateNode,
            onUpsertKeyframe: widget.onUpsertKeyframe,
            onRemoveKeyframe: widget.onRemoveKeyframe,
            onCopyKeyframe: widget.onCopyKeyframe,
            onPasteKeyframe: widget.onPasteKeyframe,
            onSeek: widget.onSeek,
          )
        else ...[
          Row(
            children: AnimationCategory.values.map((cat) {
              final selected = _selectedCategory == cat;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: cat == AnimationCategory.values.last ? 0 : 6,
                  ),
                  child: GestureDetector(
                    onTap: () {
                      Haptics.selection();
                      setState(() => _selectedCategory = cat);
                    },
                    child: Container(
                      height: 34,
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
                        cat.label,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 11.5,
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${activeMeta.name}: ${activeMeta.description}',
                  style: AppTypography.bodySmall.copyWith(fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _showMiniPreview = !_showMiniPreview),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 28),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  _showMiniPreview ? 'Hide Sample' : 'Sample Loop',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
          if (_showMiniPreview && activeMeta.id != 'none') ...[
            PresetMiniPreview(preset: activeMeta, height: 84),
            const SizedBox(height: 10),
          ],
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: presets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final preset = presets[idx];
                final selected = preset.id == activeId;
                return GestureDetector(
                  onTap: () => _selectPreset(preset),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.22)
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color:
                            selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      preset.name,
                      style: AppTypography.headingSmall.copyWith(
                        fontSize: 12.5,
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
          Text('EASING CURVE', style: AppTypography.labelSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: EasingType.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final easing = EasingType.values[idx];
                final selected = _config.easing == easing;
                return ChoiceChip(
                  label: Text(easing.label),
                  selected: selected,
                  onSelected: (_) {
                    Haptics.selection();
                    widget.onUpdate(_config.copyWith(easing: easing));
                  },
                  selectedColor: AppColors.primary.withValues(alpha: 0.22),
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                  labelStyle: AppTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: selected
                        ? AppColors.primaryBright
                        : AppColors.textSecondary,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (activeMeta.supportsDirection) ...[
            Text('DIRECTION', style: AppTypography.labelSmall),
            const SizedBox(height: 8),
            Row(
              children: AnimationDirection.values.map((dir) {
                final selected = _config.direction == dir;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: dir == AnimationDirection.values.last ? 0 : 6,
                    ),
                    child: ChoiceChip(
                      label: Text(dir.label),
                      selected: selected,
                      onSelected: (_) {
                        Haptics.selection();
                        widget.onUpdate(_config.copyWith(direction: dir));
                      },
                      selectedColor: AppColors.primary.withValues(alpha: 0.22),
                      backgroundColor: AppColors.surfaceElevated,
                      side: BorderSide(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Text('Intensity', style: AppTypography.bodySmall),
              const Spacer(),
              Text(
                '${(_config.intensity * 100).round()}%',
                style: AppTypography.numericMono,
              ),
            ],
          ),
          Slider(
            value: _config.intensity,
            min: 0.2,
            max: 2.0,
            onChanged: (v) => widget.onUpdate(
              _config.copyWith(intensity: v),
              transient: true,
            ),
            onChangeEnd: (_) => widget.onTransientEnd(),
          ),
          if (activeMeta.supportsSpeed ||
              _config.continuousId != 'none') ...[
            Row(
              children: [
                Text('Motion Speed', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${_config.speed.toStringAsFixed(1)}×',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: _config.speed,
              min: 0.3,
              max: 2.5,
              onChanged: (v) => widget.onUpdate(
                _config.copyWith(speed: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
          ],
          if (activeMeta.supportsStagger) ...[
            Row(
              children: [
                Text('Stagger Interval', style: AppTypography.bodySmall),
                const Spacer(),
                Text(
                  '${(_config.staggerIntervalSec * 1000).round()} ms',
                  style: AppTypography.numericMono,
                ),
              ],
            ),
            Slider(
              value: _config.staggerIntervalSec,
              min: 0.01,
              max: 0.18,
              onChanged: (v) => widget.onUpdate(
                _config.copyWith(staggerIntervalSec: v),
                transient: true,
              ),
              onChangeEnd: (_) => widget.onTransientEnd(),
            ),
          ],
        ],
      ],
    );
  }
}
