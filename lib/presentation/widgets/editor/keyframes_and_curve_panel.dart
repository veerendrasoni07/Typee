import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/engine/keyframe_evaluator.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/domain/models/motion_path.dart';
import 'package:uuid/uuid.dart';

class KeyframesAndCurvePanel extends StatefulWidget {
  final CompositionLayer node;
  final double currentTimeSec;
  final Keyframe? copiedKeyframe;
  final ValueChanged<CompositionLayer> onUpdateNode;
  final void Function(AnimatableProperty prop, Keyframe kf) onUpsertKeyframe;
  final void Function(AnimatableProperty prop, String kfId) onRemoveKeyframe;
  final ValueChanged<Keyframe> onCopyKeyframe;
  final void Function(AnimatableProperty prop, double timeSec) onPasteKeyframe;
  final ValueChanged<double> onSeek;

  const KeyframesAndCurvePanel({
    super.key,
    required this.node,
    required this.currentTimeSec,
    required this.copiedKeyframe,
    required this.onUpdateNode,
    required this.onUpsertKeyframe,
    required this.onRemoveKeyframe,
    required this.onCopyKeyframe,
    required this.onPasteKeyframe,
    required this.onSeek,
  });

  @override
  State<KeyframesAndCurvePanel> createState() => _KeyframesAndCurvePanelState();
}

class _KeyframesAndCurvePanelState extends State<KeyframesAndCurvePanel> {
  AnimatableProperty _selectedProp = AnimatableProperty.x;
  String? _selectedKeyframeId;
  static const _uuid = Uuid();

  double _defaultPropValue(AnimatableProperty prop) {
    final node = widget.node;
    return switch (prop) {
      AnimatableProperty.x => node.x,
      AnimatableProperty.y => node.y,
      AnimatableProperty.scaleX => node.scaleX,
      AnimatableProperty.scaleY => node.scaleY,
      AnimatableProperty.rotationDeg => node.rotationDeg,
      AnimatableProperty.opacity => node.opacity,
      AnimatableProperty.fillColor =>
        (node.textData?.colorValue ?? node.shapeData?.fillColorValue ?? 0xFFFFFFFF)
            .toDouble(),
      AnimatableProperty.strokeColor =>
        (node.textData?.strokeColorValue ??
                node.shapeData?.strokeColorValue ??
                0xFF8B5CF6)
            .toDouble(),
      AnimatableProperty.strokeWidth =>
        node.textData?.strokeWidth ?? node.shapeData?.strokeWidth ?? 3.0,
      AnimatableProperty.blur => 0.0,
      AnimatableProperty.shadowBlur => node.textData?.shadowBlur ?? 16.0,
      AnimatableProperty.letterSpacing => node.textData?.letterSpacing ?? 0.0,
      AnimatableProperty.maskProgress => node.mask.progress,
      AnimatableProperty.extrusionDepth => node.textData?.extrusionDepth ?? 8.0,
      AnimatableProperty.gradientShift => 0.0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.node;
    final track = node.trackFor(_selectedProp);
    final kfs = track?.sortedKeyframes ?? const <Keyframe>[];
    final localTime = KeyframeEvaluator.mapLocalTime(
      compositionTimeSec: widget.currentTimeSec,
      startTimeSec: node.startTimeSec,
      endTimeSec: node.endTimeSec,
      mode: node.playbackMode,
    );

    Keyframe? activeKf;
    for (final k in kfs) {
      if (k.id == _selectedKeyframeId) {
        activeKf = k;
        break;
      }
    }
    activeKf ??= kfs.isNotEmpty ? kfs.first : null;

    final currentVal = KeyframeEvaluator.evaluateTrack(
          track ?? PropertyTrack(property: _selectedProp, keyframes: const []),
          localTime,
        ) ??
        _defaultPropValue(_selectedProp);

    final motionPath = node.motionPath ?? const MotionPathConfig();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Playback Mode + Spring
        Text('PLAYBACK & SPRING', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        Row(
          children: PlaybackLoopMode.values.map((m) {
            final selected = node.playbackMode == m;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: m == PlaybackLoopMode.values.last ? 0 : 6,
                ),
                child: ChoiceChip(
                  label: Center(
                    child: Text(m.label, style: const TextStyle(fontSize: 11)),
                  ),
                  selected: selected,
                  onSelected: (_) {
                    Haptics.selection();
                    widget.onUpdateNode(node.copyWith(playbackMode: m));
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
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text('Spring Physics Settle', style: AppTypography.bodyMedium),
          value: node.spring.enabled,
          onChanged: (v) => widget.onUpdateNode(
            node.copyWith(spring: node.spring.copyWith(enabled: v)),
          ),
        ),
        if (node.spring.enabled) ...[
          Row(
            children: [
              Text('Stiffness ${node.spring.stiffness.round()}',
                  style: AppTypography.bodySmall),
              Expanded(
                child: Slider(
                  value: node.spring.stiffness,
                  min: 50,
                  max: 400,
                  onChanged: (v) => widget.onUpdateNode(
                    node.copyWith(
                      spring: node.spring.copyWith(stiffness: v),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],

        const Divider(height: 20),
        Text('KEYFRAME TRACKS', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<AnimatableProperty>(
                initialValue: _selectedProp,
                isExpanded: true,
                decoration: const InputDecoration(
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                dropdownColor: AppColors.surfaceElevated,
                items: AnimatableProperty.values
                    .map(
                      (p) => DropdownMenuItem(value: p, child: Text(p.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _selectedProp = v;
                      _selectedKeyframeId = null;
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () {
                Haptics.medium();
                final id = 'kf_${_uuid.v4().substring(0, 6)}';
                final kf = Keyframe(
                  id: id,
                  timeSec: double.parse(localTime.toStringAsFixed(2)),
                  value: currentVal,
                  easing: EasingType.easeOut,
                );
                widget.onUpsertKeyframe(_selectedProp, kf);
                setState(() => _selectedKeyframeId = id);
              },
              icon: const Icon(Icons.diamond_outlined, size: 16),
              label: const Text('+ Key', style: TextStyle(fontSize: 12)),
            ),
            if (widget.copiedKeyframe != null) ...[
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Paste Keyframe',
                icon: const Icon(Icons.paste_rounded, size: 18),
                onPressed: () =>
                    widget.onPasteKeyframe(_selectedProp, localTime),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),

        if (kfs.isEmpty)
          Text(
            'No keyframes on ${_selectedProp.label}. Scrub playhead and tap + Key.',
            style: AppTypography.bodySmall,
          )
        else ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kfs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final kf = kfs[idx];
                final isSel = kf.id == activeKf?.id;
                return ChoiceChip(
                  avatar: const Icon(Icons.diamond, size: 13),
                  label: Text('${kf.timeSec.toStringAsFixed(2)}s'),
                  selected: isSel,
                  onSelected: (_) {
                    Haptics.selection();
                    setState(() => _selectedKeyframeId = kf.id);
                    widget.onSeek(node.startTimeSec + kf.timeSec);
                  },
                  selectedColor: AppColors.primary.withValues(alpha: 0.24),
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(
                    color: isSel ? AppColors.primary : AppColors.border,
                  ),
                );
              },
            ),
          ),
          if (activeKf != null) ...[
            const SizedBox(height: 10),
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
                      Text(
                        'Key @ ${activeKf.timeSec.toStringAsFixed(2)}s',
                        style: AppTypography.numericMono,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Copy Keyframe',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        onPressed: () => widget.onCopyKeyframe(activeKf!),
                      ),
                      IconButton(
                        tooltip: 'Delete Keyframe',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppColors.error,
                        ),
                        onPressed: () => widget.onRemoveKeyframe(
                          _selectedProp,
                          activeKf!.id,
                        ),
                      ),
                    ],
                  ),
                  if (!_selectedProp.isColor)
                    Slider(
                      value: activeKf.value
                          .clamp(_selectedProp.min, _selectedProp.max),
                      min: _selectedProp.min,
                      max: _selectedProp.max,
                      onChanged: (v) => widget.onUpsertKeyframe(
                        _selectedProp,
                        activeKf!.copyWith(value: v),
                      ),
                    ),
                  DropdownButtonFormField<EasingType>(
                    initialValue: activeKf.easing,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Interpolation Curve',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    dropdownColor: AppColors.surfaceElevated,
                    items: EasingType.values
                        .map((e) =>
                            DropdownMenuItem(value: e, child: Text(e.label)))
                        .toList(),
                    onChanged: (e) {
                      if (e != null) {
                        widget.onUpsertKeyframe(
                          _selectedProp,
                          activeKf!.copyWith(
                            easing: e,
                            bezier: e == EasingType.customBezier
                                ? (activeKf.bezier ?? const CubicBezierPoints())
                                : activeKf.bezier,
                          ),
                        );
                      }
                    },
                  ),
                  if (activeKf.easing == EasingType.customBezier) ...[
                    const SizedBox(height: 10),
                    BezierCurveEditorWidget(
                      points: activeKf.bezier ?? const CubicBezierPoints(),
                      onChanged: (pts) => widget.onUpsertKeyframe(
                        _selectedProp,
                        activeKf!.copyWith(bezier: pts),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],

        const Divider(height: 24),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text('Motion Path Spline', style: AppTypography.headingSmall),
          subtitle: Text(
            'Animate layer along a Bezier curve',
            style: AppTypography.bodySmall,
          ),
          value: motionPath.enabled,
          onChanged: (v) => widget.onUpdateNode(
            node.copyWith(motionPath: motionPath.copyWith(enabled: v)),
          ),
        ),
        if (motionPath.enabled) ...[
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Orient to Path', style: AppTypography.bodySmall),
                  value: motionPath.orientToPath,
                  onChanged: (v) => widget.onUpdateNode(
                    node.copyWith(
                      motionPath: motionPath.copyWith(orientToPath: v ?? false),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Closed Loop', style: AppTypography.bodySmall),
                  value: motionPath.closed,
                  onChanged: (v) => widget.onUpdateNode(
                    node.copyWith(
                      motionPath: motionPath.copyWith(closed: v ?? false),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text('End Time ${motionPath.endTimeSec.toStringAsFixed(1)}s',
                  style: AppTypography.bodySmall),
              Expanded(
                child: Slider(
                  value: motionPath.endTimeSec.clamp(0.3, 15.0),
                  min: 0.3,
                  max: 15.0,
                  onChanged: (v) => widget.onUpdateNode(
                    node.copyWith(
                      motionPath: motionPath.copyWith(endTimeSec: v),
                    ),
                  ),
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: () {
              final nextPts = List<MotionPathPoint>.from(motionPath.points)
                ..add(const MotionPathPoint(x: 0.5, y: 0.25));
              widget.onUpdateNode(
                node.copyWith(motionPath: motionPath.copyWith(points: nextPts)),
              );
            },
            icon: const Icon(Icons.add_location_alt_outlined, size: 16),
            label: Text('Add Waypoint (${motionPath.points.length})'),
          ),
        ],
      ],
    );
  }
}

/// Interactive visual Cubic Bezier easing curve editor.
class BezierCurveEditorWidget extends StatefulWidget {
  final CubicBezierPoints points;
  final ValueChanged<CubicBezierPoints> onChanged;

  const BezierCurveEditorWidget({
    super.key,
    required this.points,
    required this.onChanged,
  });

  @override
  State<BezierCurveEditorWidget> createState() =>
      _BezierCurveEditorWidgetState();
}

class _BezierCurveEditorWidgetState extends State<BezierCurveEditorWidget> {
  int? _draggingHandle; // 1 or 2

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CUBIC BEZIER (${widget.points.x1.toStringAsFixed(2)}, ${widget.points.y1.toStringAsFixed(2)}, ${widget.points.x2.toStringAsFixed(2)}, ${widget.points.y2.toStringAsFixed(2)})',
          style: AppTypography.numericMono.copyWith(fontSize: 10),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 132,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, box) {
              const pad = 16.0;
              final w = box.maxWidth - pad * 2;
              final h = box.maxHeight - pad * 2;

              Offset toScreen(double nx, double ny) => Offset(
                    pad + nx * w,
                    pad + (1.0 - ny) * h,
                  );

              return GestureDetector(
                onPanStart: (d) {
                  final p1 = toScreen(widget.points.x1, widget.points.y1);
                  final p2 = toScreen(widget.points.x2, widget.points.y2);
                  final d1 = (d.localPosition - p1).distance;
                  final d2 = (d.localPosition - p2).distance;
                  _draggingHandle = d1 <= d2 ? 1 : 2;
                },
                onPanUpdate: (d) {
                  final nx = ((d.localPosition.dx - pad) / w).clamp(0.0, 1.0);
                  final ny =
                      (1.0 - (d.localPosition.dy - pad) / h).clamp(-0.4, 1.4);
                  if (_draggingHandle == 1) {
                    widget.onChanged(widget.points.copyWith(x1: nx, y1: ny));
                  } else if (_draggingHandle == 2) {
                    widget.onChanged(widget.points.copyWith(x2: nx, y2: ny));
                  }
                },
                onPanEnd: (_) => _draggingHandle = null,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: CustomPaint(
                    painter: _BezierGraphPainter(widget.points, pad),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BezierGraphPainter extends CustomPainter {
  final CubicBezierPoints pts;
  final double pad;
  _BezierGraphPainter(this.pts, this.pad);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;
    Offset pt(double nx, double ny) => Offset(pad + nx * w, pad + (1.0 - ny) * h);

    // Reference diagonal
    canvas.drawLine(
      pt(0, 0),
      pt(1, 1),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1.0,
    );

    // Curve
    final path = Path()..moveTo(pt(0, 0).dx, pt(0, 0).dy);
    for (int i = 1; i <= 40; i++) {
      final t = i / 40.0;
      final y = pts.evaluate(t);
      final p = pt(t, y);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primaryBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Handle stems & knobs
    final p1 = pt(pts.x1, pts.y1);
    final p2 = pt(pts.x2, pts.y2);
    final stemPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.7)
      ..strokeWidth = 1.4;
    canvas.drawLine(pt(0, 0), p1, stemPaint);
    canvas.drawLine(pt(1, 1), p2, stemPaint);

    canvas.drawCircle(p1, 6, Paint()..color = AppColors.secondary);
    canvas.drawCircle(p2, 6, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(covariant _BezierGraphPainter oldDelegate) =>
      oldDelegate.pts != pts;
}
