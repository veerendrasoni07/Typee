import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/color_utils.dart';
import 'package:typemotion/core/utils/haptics.dart';

class ColorPickerSheet extends StatefulWidget {
  final Color initialColor;
  final String title;
  final ValueChanged<Color> onColorChanged;

  const ColorPickerSheet({
    super.key,
    required this.initialColor,
    required this.title,
    required this.onColorChanged,
  });

  static Future<Color?> show(
    BuildContext context, {
    required Color initialColor,
    required String title,
    ValueChanged<Color>? onLiveChanged,
  }) {
    return showModalBottomSheet<Color>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return ColorPickerSheet(
          initialColor: initialColor,
          title: title,
          onColorChanged: (c) {
            onLiveChanged?.call(c);
          },
        );
      },
    );
  }

  @override
  State<ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends State<ColorPickerSheet> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
  }

  Color get _currentColor => _hsv.toColor().withValues(alpha: 1.0);

  void _updateHsv(HSVColor next) {
    setState(() => _hsv = next);
    widget.onColorChanged(_currentColor);
  }

  @override
  Widget build(BuildContext context) {
    final color = _currentColor;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(widget.title, style: AppTypography.headingMedium),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        ColorUtils.toHex(color),
                        style: AppTypography.numericMono,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('STUDIO SWATCHES', style: AppTypography.labelSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: AppColors.studioSwatches.map((swatch) {
                final selected = swatch.toARGB32() == color.toARGB32();
                return GestureDetector(
                  onTap: () {
                    Haptics.selection();
                    _updateHsv(HSVColor.fromColor(swatch));
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryBright
                            : Colors.white24,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            _HsvSlider(
              label: 'Hue',
              value: _hsv.hue,
              max: 360,
              display: '${_hsv.hue.round()}°',
              gradientColors: const [
                Color(0xFFFF0000),
                Color(0xFFFFFF00),
                Color(0xFF00FF00),
                Color(0xFF00FFFF),
                Color(0xFF0000FF),
                Color(0xFFFF00FF),
                Color(0xFFFF0000),
              ],
              onChanged: (v) => _updateHsv(_hsv.withHue(v)),
            ),
            const SizedBox(height: 12),
            _HsvSlider(
              label: 'Saturation',
              value: _hsv.saturation,
              max: 1.0,
              display: '${(_hsv.saturation * 100).round()}%',
              gradientColors: [
                HSVColor.fromAHSV(1, _hsv.hue, 0, _hsv.value).toColor(),
                HSVColor.fromAHSV(1, _hsv.hue, 1, _hsv.value).toColor(),
              ],
              onChanged: (v) => _updateHsv(_hsv.withSaturation(v)),
            ),
            const SizedBox(height: 12),
            _HsvSlider(
              label: 'Brightness',
              value: _hsv.value,
              max: 1.0,
              display: '${(_hsv.value * 100).round()}%',
              gradientColors: [
                Colors.black,
                HSVColor.fromAHSV(1, _hsv.hue, _hsv.saturation, 1).toColor(),
              ],
              onChanged: (v) => _updateHsv(_hsv.withValue(v)),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(color),
                child: const Text('Apply Color'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HsvSlider extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final String display;
  final List<Color> gradientColors;
  final ValueChanged<double> onChanged;

  const _HsvSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.display,
    required this.gradientColors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTypography.bodySmall),
            const Spacer(),
            Text(display, style: AppTypography.numericMono),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(colors: gradientColors),
                border: Border.all(color: Colors.white12),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                trackHeight: 12,
              ),
              child: Slider(
                value: value.clamp(0.0, max),
                min: 0.0,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
