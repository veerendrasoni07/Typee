import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

class TimingPanel extends StatefulWidget {
  final TimingConfig timing;
  final List<CompositionLayer> nodes;
  final CompositionLayer activeNode;
  final double currentTimeSec;
  final bool isPlaying;
  final bool loop;
  final VoidCallback onTogglePlay;
  final VoidCallback onRestart;
  final ValueChanged<int> onStepFrames;
  final VoidCallback onToggleLoop;
  final ValueChanged<double> onSeek;
  final ValueChanged<String> onSelectNode;
  final void Function(CompositionLayer updated, {bool transient}) onUpdateNode;
  final void Function(TimingConfig updated, {bool transient}) onUpdateTiming;
  final VoidCallback onTransientEnd;

  const TimingPanel({
    super.key,
    required this.timing,
    required this.nodes,
    required this.activeNode,
    required this.currentTimeSec,
    required this.isPlaying,
    required this.loop,
    required this.onTogglePlay,
    required this.onRestart,
    required this.onStepFrames,
    required this.onToggleLoop,
    required this.onSeek,
    required this.onSelectNode,
    required this.onUpdateNode,
    required this.onUpdateTiming,
    required this.onTransientEnd,
  });

  @override
  State<TimingPanel> createState() => _TimingPanelState();
}

class _TimingPanelState extends State<TimingPanel> {
  double _zoom = 1.0;

  @override
  Widget build(BuildContext context) {
    final timing = widget.timing;
    final total = timing.totalDurationSec;
    final activeNode = widget.activeNode;
    final sorted = List<CompositionLayer>.from(widget.nodes)
      ..sort((a, b) => b.zIndex.compareTo(a.zIndex));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        // Transport controls + frame stepping + Playhead timestamp
        Row(
          children: [
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(38, 38),
              ),
              icon: Icon(
                widget.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
              ),
              onPressed: widget.onTogglePlay,
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Step Back 1 Frame',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.skip_previous_rounded, size: 20),
              onPressed: () => widget.onStepFrames(-1),
            ),
            IconButton(
              tooltip: 'Step Forward 1 Frame',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.skip_next_rounded, size: 20),
              onPressed: () => widget.onStepFrames(1),
            ),
            IconButton(
              tooltip: 'Restart',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.replay_rounded, size: 19),
              onPressed: widget.onRestart,
            ),
            IconButton(
              tooltip: 'Loop Playback',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.repeat_rounded,
                size: 19,
                color: widget.loop
                    ? AppColors.primaryBright
                    : AppColors.textTertiary,
              ),
              onPressed: widget.onToggleLoop,
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                '${widget.currentTimeSec.toStringAsFixed(2)}s / ${total.toStringAsFixed(1)}s',
                style: AppTypography.numericMono.copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Multi-layer scrollable timeline tracks + playhead
        Container(
          padding: const EdgeInsets.all(10),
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
                  Expanded(
                    child: Text(
                      'MULTI-LAYER TIMELINE',
                      style: AppTypography.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('Zoom ${_zoom.toStringAsFixed(1)}×',
                      style: AppTypography.numericMono.copyWith(fontSize: 10)),
                  SizedBox(
                    width: 82,
                    height: 24,
                    child: Slider(
                      value: _zoom,
                      min: 1.0,
                      max: 3.5,
                      onChanged: (v) => setState(() => _zoom = v),
                    ),
                  ),
                ],
              ),
              Slider(
                value: widget.currentTimeSec.clamp(0.0, total),
                min: 0.0,
                max: total,
                onChanged: widget.onSeek,
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final trackWidth = constraints.maxWidth * _zoom;
                  final playheadX =
                      (widget.currentTimeSec / total).clamp(0.0, 1.0) *
                          trackWidth;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: trackWidth,
                      child: Stack(
                        children: [
                          Column(
                            children: sorted.map((node) {
                              final selected = node.id == activeNode.id;
                              final startFrac =
                                  (node.startTimeSec / total).clamp(0.0, 1.0);
                              final endFrac =
                                  (node.endTimeSec / total).clamp(0.0, 1.0);
                              final barLeft = startFrac * trackWidth;
                              final barWidth = math.max(
                                18.0,
                                (endFrac - startFrac) * trackWidth,
                              );
                              final kfTimes = [
                                for (final t in node.tracks)
                                  for (final k in t.keyframes)
                                    (node.startTimeSec + k.timeSec)
                                        .clamp(0.0, total),
                              ];

                              return GestureDetector(
                                onTap: () {
                                  Haptics.selection();
                                  widget.onSelectNode(node.id);
                                },
                                child: Container(
                                  height: 30,
                                  margin: const EdgeInsets.only(bottom: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.borderSubtle,
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      Positioned(
                                        left: barLeft,
                                        top: 3,
                                        bottom: 3,
                                        width: barWidth,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? AppColors.primary
                                                    .withValues(alpha: 0.65)
                                                : AppColors.surfaceHighlight,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            node.name,
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                              fontSize: 9.5,
                                              color: Colors.white,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      // Keyframe diamonds
                                      for (final kt in kfTimes)
                                        Positioned(
                                          left: ((kt / total) * trackWidth - 4)
                                              .clamp(0.0, trackWidth - 8),
                                          top: 10,
                                          child: Transform.rotate(
                                            angle: math.pi / 4,
                                            child: Container(
                                              width: 7,
                                              height: 7,
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          // Playhead vertical line
                          Positioned(
                            left: playheadX.clamp(0.0, trackWidth - 2),
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 2,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Text(
          'SELECTED TRACK TRIM (${activeNode.name})',
          style: AppTypography.labelSmall,
        ),
        const SizedBox(height: 6),
        _TimingSlider(
          label: 'Layer Start',
          value: activeNode.startTimeSec,
          min: 0.0,
          max: (activeNode.endTimeSec - 0.2).clamp(0.1, total),
          display: '${activeNode.startTimeSec.toStringAsFixed(2)} s',
          onChanged: (v) => widget.onUpdateNode(
            activeNode.copyWith(startTimeSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Layer End',
          value: activeNode.endTimeSec,
          min: (activeNode.startTimeSec + 0.2).clamp(0.2, total),
          max: total,
          display: '${activeNode.endTimeSec.toStringAsFixed(2)} s',
          onChanged: (v) => widget.onUpdateNode(
            activeNode.copyWith(endTimeSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),

        const Divider(height: 20),
        Text('COMPOSITION TIMING', style: AppTypography.labelSmall),
        const SizedBox(height: 6),
        _TimingSlider(
          label: 'Total Duration',
          value: timing.totalDurationSec,
          min: AppConstants.minCompositionDurationSec,
          max: AppConstants.maxCompositionDurationSec,
          display: '${timing.totalDurationSec.toStringAsFixed(1)} s',
          onChanged: (v) => widget.onUpdateTiming(
            timing.copyWith(totalDurationSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Entrance Duration',
          value: timing.entranceDurationSec,
          min: 0.2,
          max: (total - timing.delaySec).clamp(0.3, total),
          display: '${timing.entranceDurationSec.toStringAsFixed(2)} s',
          onChanged: (v) => widget.onUpdateTiming(
            timing.copyWith(entranceDurationSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Exit Duration',
          value: timing.exitDurationSec,
          min: 0.0,
          max: (total - timing.delaySec - 0.2).clamp(0.1, total),
          display: '${timing.exitDurationSec.toStringAsFixed(2)} s',
          onChanged: (v) => widget.onUpdateTiming(
            timing.copyWith(exitDurationSec: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
        ),
        _TimingSlider(
          label: 'Start Delay',
          value: timing.delaySec,
          min: 0.0,
          max: (total * 0.4).clamp(0.2, 5.0),
          display: '${timing.delaySec.toStringAsFixed(2)} s',
          onChanged: (v) => widget.onUpdateTiming(
            timing.copyWith(delaySec: v),
            transient: true,
          ),
          onChangeEnd: (_) => widget.onTransientEnd(),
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
                    widget.onUpdateTiming(timing.copyWith(fps: fps));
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
