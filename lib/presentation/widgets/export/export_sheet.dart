import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/state/settings_notifier.dart';

class ExportSheet extends ConsumerStatefulWidget {
  final Project project;
  final double currentTimeSec;
  final ValueChanged<ExportConfig> onStartExport;

  const ExportSheet({
    super.key,
    required this.project,
    required this.currentTimeSec,
    required this.onStartExport,
  });

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  late ExportConfig _config;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider).asData?.value;
    _config = ExportConfig(
      format: ExportFormat.mp4,
      resolution: settings?.defaultResolution ?? ExportResolution.p1080,
      quality: settings?.defaultQuality ?? ExportQuality.high,
      fps: widget.project.timing.fps,
      stillTimestampSec: widget.currentTimeSec,
    );
  }

  @override
  Widget build(BuildContext context) {
    final (targetW, targetH) = _config.computeTargetDimensions(
      widget.project.width,
      widget.project.height,
    );
    final estMb = _config.estimateSizeMb(
      widget.project.width,
      widget.project.height,
      widget.project.timing.totalDurationSec,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
            Text('Export Composition', style: AppTypography.headingMedium),
            const SizedBox(height: 16),

            Text('FORMAT', style: AppTypography.labelSmall),
            const SizedBox(height: 8),
            Row(
              children: ExportFormat.values.map((fmt) {
                final selected = _config.format == fmt;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: fmt == ExportFormat.values.last ? 0 : 8,
                    ),
                    child: GestureDetector(
                      onTap: () {
                        Haptics.selection();
                        setState(() => _config = _config.copyWith(format: fmt));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              fmt.extension.toUpperCase(),
                              style: AppTypography.headingSmall.copyWith(
                                color: selected
                                    ? AppColors.primaryBright
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              fmt == ExportFormat.mp4
                                  ? 'H.264'
                                  : (fmt == ExportFormat.gif
                                      ? 'Loop'
                                      : 'Still'),
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
            Text(_config.format.description, style: AppTypography.bodySmall),
            const SizedBox(height: 16),

            Text('RESOLUTION', style: AppTypography.labelSmall),
            const SizedBox(height: 8),
            Row(
              children: ExportResolution.values.map((res) {
                final selected = _config.resolution == res;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: res == ExportResolution.values.last ? 0 : 8,
                    ),
                    child: ChoiceChip(
                      label: Center(child: Text(res.label)),
                      selected: selected,
                      onSelected: (_) {
                        Haptics.selection();
                        setState(
                          () => _config = _config.copyWith(resolution: res),
                        );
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

            if (_config.format == ExportFormat.png)
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('Transparent Background',
                    style: AppTypography.bodyMedium),
                subtitle: Text(
                  'Export alpha-transparent PNG without backdrop',
                  style: AppTypography.bodySmall,
                ),
                value: _config.transparentBackground,
                onChanged: (v) => setState(
                  () => _config = _config.copyWith(transparentBackground: v),
                ),
              ),
            if (_config.format != ExportFormat.png) ...[
              const SizedBox(height: 16),
              Text('QUALITY', style: AppTypography.labelSmall),
              const SizedBox(height: 8),
              Row(
                children: ExportQuality.values.map((q) {
                  final selected = _config.quality == q;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: q == ExportQuality.values.last ? 0 : 8,
                      ),
                      child: ChoiceChip(
                        label: Center(child: Text(q.label)),
                        selected: selected,
                        onSelected: (_) {
                          Haptics.selection();
                          setState(
                            () => _config = _config.copyWith(quality: q),
                          );
                        },
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        backgroundColor: AppColors.surfaceElevated,
                        side: BorderSide(
                          color:
                              selected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StatCol(label: 'OUTPUT', value: '$targetW×$targetH'),
                  _StatCol(
                    label: _config.format == ExportFormat.gif
                        ? 'GIF FPS'
                        : (_config.format == ExportFormat.png
                            ? 'FRAME'
                            : 'FPS'),
                    value: _config.format == ExportFormat.gif
                        ? '${_config.fps.clamp(12, 20)}'
                        : (_config.format == ExportFormat.png
                            ? '${_config.stillTimestampSec.toStringAsFixed(1)}s'
                            : '${_config.fps}'),
                  ),
                  _StatCol(
                    label: 'EST. SIZE',
                    value: '~${estMb.toStringAsFixed(1)} MB',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onStartExport(_config);
                },
                icon: const Icon(Icons.file_download_outlined),
                label: Text('Export ${_config.format.extension.toUpperCase()}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;
  const _StatCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSmall.copyWith(fontSize: 10)),
        const SizedBox(height: 3),
        Text(value, style: AppTypography.numericMono),
      ],
    );
  }
}
