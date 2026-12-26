import 'package:flutter/material.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/timing_config.dart';

class TimingPanel extends StatelessWidget {
  final TimingConfig timing;
  final double currentTimeSec;
  final bool isPlaying;
  final bool loop;
  final VoidCallback onTogglePlay;
  final VoidCallback onRestart;
  final VoidCallback onToggleLoop;
  final ValueChanged<double> onSeek;
  final void Function(TimingConfig updated, {bool transient}) onUpdateTiming;
  final VoidCallback onTransientEnd;

  const TimingPanel({
    super.key,
    required this.timing,
    required this.currentTimeSec,
    required this.isPlaying,
    required this.loop,
    required this.onTogglePlay,
    required this.onRestart,
    required this.onToggleLoop,
    required this.onSeek,
    required this.onUpdateTiming,
    required this.onTransientEnd,
  });

  @override
  Widget build(BuildContext context) {
    final total = timing.totalDurationSec;
    final delayFrac = (timing.delaySec / total).clamp(0.0, 1.0);
    final entFrac = (timing.entranceDurationSec / total).clamp(0.0, 1.0);
    final holdFrac = (timing.holdDurationSec / total).clamp(0.0, 1.0);
    final exitFrac = (timing.exitDurationSec / total).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        // Transport controls + Playhead timestamp
        Row(
          children: [
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(40, 40),
              ),
              icon: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: onTogglePlay,
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Restart',
              icon: const Icon(Icons.replay_rounded),
              onPressed: onRestart,
            ),
            IconButton(
              tooltip: 'Loop Playback',
              icon: Icon(
                Icons.repeat_rounded,
                color: loop ? AppColors.primaryBright : AppColors.textTertiary,
              ),
              onPressed: onToggleLoop,
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                '${currentTimeSec.toStringAsFixed(2)}s / ${total.toStringAsFixed(2)}s',
                style: AppTypography.numericMono,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Timeline Segment Bar + Scrubber
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              // Visual segment breakdown
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 22,
                  child: Row(
                    children: [
                      if (delayFrac > 0.005)
                        Expanded(
                          flex: (delayFrac * 1000).round().clamp(1, 1000),
                          child: Container(
                            color: AppColors.surfaceHighlight,
                            alignment: Alignment.center,
                            child: Text(
                              'Delay',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 9,
                                color: AppColors.textTertiary,
                              ),
                              overflow: TextOverflow.clip,
                            ),
                          ),
                        ),
                      if (entFrac > 0.005)
                        Expanded(
                          flex: (entFrac * 1000).round().clamp(1, 1000),
                          child: Container(
                            color: AppColors.primary.withValues(alpha: 0.78),
                            alignment: Alignment.center,
                            child: Text(
                              'In ${timing.entranceDurationSec.toStringAsFixed(1)}s',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 9.5,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.clip,
                            ),
                          ),
                        ),
                      if (holdFrac > 0.005)
                        Expanded(
                          flex: (holdFrac * 1000).round().clamp(1, 1000),
                          child: Container(
                            color: AppColors.surfaceHighlight,
                            alignment: Alignment.center,
                            child: Text(
                              'Hold ${timing.holdDurationSec.toStringAsFixed(1)}s',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 9.5,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.clip,
                            ),
                          ),
                        ),
                      if (exitFrac > 0.005)
                        Expanded(
                          flex: (exitFrac * 1000).round().clamp(1, 1000),
                          child: Container(
                            color: AppColors.secondary.withValues(alpha: 0.75),
                            alignment: Alignment.center,
                            child: Text(
                              'Out ${timing.exitDurationSec.toStringAsFixed(1)}s',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 9.5,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.clip,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Slider(
                value: currentTimeSec.clamp(0.0, total),
                min: 0.0,
                max: total,
                onChanged: onSeek,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        _TimingSlider(
          label: 'Total Duration',
          value: timing.totalDurationSec,
          min: AppConstants.minCompositionDurationSec,
          max: AppConstants.maxCompositionDurationSec,
          display: '${timing.totalDurationSec.toStringAsFixed(1)} s',
          onChanged: (v) => onUpdateTiming(
            timing.copyWith(totalDurationSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Entrance Duration',
          value: timing.entranceDurationSec,
          min: 0.2,
          max: (total - timing.delaySec).clamp(0.3, total),
          display: '${timing.entranceDurationSec.toStringAsFixed(2)} s',
          onChanged: (v) => onUpdateTiming(
            timing.copyWith(entranceDurationSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Exit Duration',
          value: timing.exitDurationSec,
          min: 0.0,
          max: (total - timing.delaySec - 0.2).clamp(0.1, total),
          display: '${timing.exitDurationSec.toStringAsFixed(2)} s',
          onChanged: (v) => onUpdateTiming(
            timing.copyWith(exitDurationSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Start Delay',
          value: timing.delaySec,
          min: 0.0,
          max: (total * 0.4).clamp(0.2, 5.0),
          display: '${timing.delaySec.toStringAsFixed(2)} s',
          onChanged: (v) => onUpdateTiming(
            timing.copyWith(delaySec: v),
            transient: true,
          ),
          onChangeEnd: (_) => onTransientEnd(),
        ),

        const SizedBox(height: 6),
        Text('PROJECT FRAME RATE', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        Row(
          children: AppConstants.supportedFrameRates.map((fps) {
            final selected = timing.fps == fps;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: fps == AppConstants.supportedFrameRates.last ? 0 : 8,
                ),
                child: ChoiceChip(
                  label: Text('$fps FPS'),
                  selected: selected,
                  onSelected: (_) {
                    Haptics.selection();
                    onUpdateTiming(timing.copyWith(fps: fps));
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
      ],
    );
  }
}

class _TimingSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  const _TimingSlider({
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
    final safeMax = max < min ? min + 0.1 : max;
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
          value: value.clamp(min, safeMax),
          min: min,
          max: safeMax,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }
}
