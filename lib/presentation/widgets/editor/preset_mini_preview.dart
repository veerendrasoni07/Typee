import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/domain/engine/composition_renderer.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';

/// Plays a single looping deterministic preview for one preset.
/// Disposes cleanly when preset changes or widget leaves the tree.
class PresetMiniPreview extends StatefulWidget {
  final AnimationPresetMeta preset;
  final double height;

  const PresetMiniPreview({
    super.key,
    required this.preset,
    this.height = 116,
  });

  @override
  State<PresetMiniPreview> createState() => _PresetMiniPreviewState();
}

class _PresetMiniPreviewState extends State<PresetMiniPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant PresetMiniPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset.id != widget.preset.id) {
      _controller.reset();
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Project _buildSampleProject() {
    final p = widget.preset;
    final anim = AnimationConfig(
      entranceId: (p.category == AnimationCategory.exit ||
              p.category == AnimationCategory.continuous)
          ? 'fade_in'
          : p.id,
      exitId: p.category == AnimationCategory.exit ? p.id : 'none',
      continuousId:
          p.category == AnimationCategory.continuous ? p.id : 'none',
    );
    return Project(
      id: 'preset_preview',
      name: p.name,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      width: 1080,
      height: 540,
      layers: const [
        TextLayer(
          id: 'preview_layer',
          text: 'TypeMotion',
          fontFamily: 'Syne',
          fontSize: 132,
          fontWeight: 700,
          colorValue: 0xFFF6F5F8,
        ),
      ],
      animation: anim,
      background: const BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF141224, 0xFF231847, 0xFF0E0E15],
        gradientAngleDeg: 135,
      ),
      timing: const TimingConfig(
        totalDurationSec: 2.4,
        entranceDurationSec: 0.85,
        exitDurationSec: 0.65,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final project = _buildSampleProject();
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final timeSec = _controller.value * project.timing.totalDurationSec;
          return CustomPaint(
            painter: _MiniPreviewPainter(project: project, timeSec: timeSec),
          );
        },
      ),
    );
  }
}

class _MiniPreviewPainter extends CustomPainter {
  final Project project;
  final double timeSec;

  _MiniPreviewPainter({required this.project, required this.timeSec});

  @override
  void paint(Canvas canvas, Size size) {
    CompositionRenderer.paintFrame(canvas, size, project, timeSec);
  }

  @override
  bool shouldRepaint(covariant _MiniPreviewPainter oldDelegate) {
    return oldDelegate.timeSec != timeSec || oldDelegate.project != project;
  }
}
