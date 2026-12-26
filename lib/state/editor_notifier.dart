import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/domain/engine/history_stack.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/effect_item.dart';
import 'package:typemotion/domain/models/keyframe.dart';
import 'package:typemotion/domain/models/mask_config.dart';
import 'package:typemotion/domain/models/motion_path.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';
import 'package:typemotion/state/project_list_notifier.dart';
import 'package:typemotion/state/providers.dart';
import 'package:uuid/uuid.dart';

class EditorState {
  final HistoryStack<Project> history;
  final String? selectedNodeId;
  final bool showSafeGuides;
  final bool showSelectionHandles;
  final double previewScale;
  final bool isSaving;
  final bool hasUnsavedChanges;
  final String? missingAssetWarning;
  final Keyframe? copiedKeyframe;

  const EditorState({
    required this.history,
    this.selectedNodeId,
    this.showSafeGuides = false,
    this.showSelectionHandles = true,
    this.previewScale = 1.0,
    this.isSaving = false,
    this.hasUnsavedChanges = false,
    this.missingAssetWarning,
    this.copiedKeyframe,
  });

  Project get project => history.current;

  CompositionLayer get activeNode {
    final nodes = project.nodes;
    if (nodes.isEmpty) {
      return CompositionLayer.fromTextLayer(const TextLayer(id: 'layer_1'));
    }
    if (selectedNodeId != null) {
      for (final n in nodes) {
        if (n.id == selectedNodeId) return n;
      }
    }
    return nodes.first;
  }

  int get activeLayerIndex {
    final id = activeNode.id;
    final idx = project.nodes.indexWhere((n) => n.id == id);
    return idx < 0 ? 0 : idx;
  }

  TextLayer get activeLayer {
    final node = activeNode;
    if (node.type == LayerType.text && node.textData != null) {
      return node.textData!;
    }
    return project.primaryLayer;
  }

  bool get canUndo => history.canUndo;
  bool get canRedo => history.canRedo;

  EditorState copyWith({
    HistoryStack<Project>? history,
    String? selectedNodeId,
    bool? showSafeGuides,
    bool? showSelectionHandles,
    double? previewScale,
    bool? isSaving,
    bool? hasUnsavedChanges,
    String? missingAssetWarning,
    bool clearWarning = false,
    Keyframe? copiedKeyframe,
  }) {
    return EditorState(
      history: history ?? this.history,
      selectedNodeId: selectedNodeId ?? this.selectedNodeId,
      showSafeGuides: showSafeGuides ?? this.showSafeGuides,
      showSelectionHandles: showSelectionHandles ?? this.showSelectionHandles,
      previewScale: previewScale ?? this.previewScale,
      isSaving: isSaving ?? this.isSaving,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      missingAssetWarning: clearWarning
          ? null
          : (missingAssetWarning ?? this.missingAssetWarning),
      copiedKeyframe: copiedKeyframe ?? this.copiedKeyframe,
    );
  }
}

final editorProvider = NotifierProvider<EditorNotifier, EditorState?>(
  EditorNotifier.new,
);

class EditorNotifier extends Notifier<EditorState?> {
  static const _uuid = Uuid();
  Timer? _autosaveTimer;
  Project? _transientBaseline;

  @override
  EditorState? build() {
    ref.onDispose(() {
      _autosaveTimer?.cancel();
    });
    return null;
  }

  Future<void> openProject(Project project, {bool showSafeGuides = false}) async {
    _autosaveTimer?.cancel();
    _transientBaseline = null;

    final firstId = project.nodes.isNotEmpty ? project.nodes.first.id : null;
    state = EditorState(
      history: HistoryStack.initial(
        project,
        maxDepth: AppConstants.maxUndoHistory,
        equals: (a, b) => a.contentEquals(b),
      ),
      selectedNodeId: firstId,
      showSafeGuides: showSafeGuides,
    );

    final assets = ref.read(assetManagerProvider);
    String? warning;
    if (project.background.type == BackgroundType.image &&
        project.background.imagePath != null) {
      if (!await assets.assetExists(project.background.imagePath)) {
        warning =
            'Background image file is missing on device. Re-pick an image or switch background.';
      }
    }
    if (warning == null) {
      for (final node in project.nodes) {
        final imgPath = node.imageData?.imagePath;
        if (imgPath != null && !await assets.assetExists(imgPath)) {
          warning = 'One or more layer images are missing on device.';
          break;
        }
      }
    }
    if (warning != null && state?.project.id == project.id) {
      state = state?.copyWith(missingAssetWarning: warning);
    }
  }

  void _commitProjectChange(Project updated, {String? selectNodeId}) {
    final current = state;
    if (current == null) return;
    final stamped = updated.copyWith(updatedAt: DateTime.now());
    state = current.copyWith(
      history: current.history.push(stamped),
      selectedNodeId: selectNodeId ?? current.selectedNodeId,
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void beginTransientEdit() {
    final current = state;
    if (current == null) return;
    _transientBaseline ??= current.project;
  }

  void applyTransientProject(Project updated) {
    final current = state;
    if (current == null) return;
    final stamped = updated.copyWith(updatedAt: DateTime.now());
    state = current.copyWith(
      history: current.history.replaceCurrent(stamped),
      hasUnsavedChanges: true,
    );
  }

  void endTransientEdit() {
    final current = state;
    final baseline = _transientBaseline;
    _transientBaseline = null;
    if (current == null || baseline == null) return;
    state = current.copyWith(
      history: current.history.commitFromBaseline(baseline, current.project),
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void selectNode(String nodeId) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(selectedNodeId: nodeId);
  }

  void selectLayer(int index) {
    final current = state;
    if (current == null || current.project.nodes.isEmpty) return;
    final idx = index.clamp(0, current.project.nodes.length - 1);
    state = current.copyWith(selectedNodeId: current.project.nodes[idx].id);
  }

  void updateSelectedNode(CompositionLayer updated, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final nodes = List<CompositionLayer>.from(current.project.nodes);
    final idx = nodes.indexWhere((n) => n.id == updated.id);
    if (idx < 0) return;
    nodes[idx] = updated;
    final nextProject = current.project.copyWith(nodes: nodes);
    if (transient) {
      beginTransientEdit();
      applyTransientProject(nextProject);
    } else {
      _commitProjectChange(nextProject);
    }
  }

  void updateActiveLayer(TextLayer updated, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    if (node.type == LayerType.text) {
      updateSelectedNode(
        node.copyWith(
          textData: updated,
          x: updated.x,
          y: updated.y,
          rotationDeg: updated.rotationDeg,
          opacity: updated.opacity,
        ),
        transient: transient,
      );
      return;
    }
    // Fallback: update first text node if non-text node is selected
    final nextProject = current.project.withPrimaryLayer(updated);
    if (transient) {
      beginTransientEdit();
      applyTransientProject(nextProject);
    } else {
      _commitProjectChange(nextProject);
    }
  }

  int _nextZIndex(Project project) {
    if (project.nodes.isEmpty) return 0;
    int maxZ = project.nodes.first.zIndex;
    for (final n in project.nodes) {
      if (n.zIndex > maxZ) maxZ = n.zIndex;
    }
    return maxZ + 1;
  }

  void addTextLayer() {
    final current = state;
    if (current == null || current.project.nodes.length >= 16) return;
    final id = 'text_${_uuid.v4().substring(0, 8)}';
    final total = current.project.timing.totalDurationSec;
    final text = TextLayer(
      id: id,
      text: 'Subtitle Line',
      fontFamily: 'Inter',
      fontSize: 52,
      fontWeight: 600,
      y: 0.68,
    );
    final node = CompositionLayer.fromTextLayer(
      text,
      name: 'Text ${current.project.nodes.length + 1}',
      zIndex: _nextZIndex(current.project),
      endTimeSec: total,
    );
    _commitProjectChange(
      current.project.copyWith(nodes: [...current.project.nodes, node]),
      selectNodeId: id,
    );
  }

  void addShapeLayer(ShapeKind kind) {
    final current = state;
    if (current == null || current.project.nodes.length >= 16) return;
    final id = 'shape_${_uuid.v4().substring(0, 8)}';
    final total = current.project.timing.totalDurationSec;
    final node = CompositionLayer(
      id: id,
      name: kind.label,
      type: LayerType.shape,
      width: kind == ShapeKind.line || kind == ShapeKind.arrow ? 0.55 : 0.36,
      height: kind == ShapeKind.line ? 0.08 : (kind == ShapeKind.arrow ? 0.16 : 0.36),
      zIndex: _nextZIndex(current.project),
      endTimeSec: total,
      animation: const AnimationConfig(entranceId: 'pop_in'),
      shapeData: ShapeLayerData(kind: kind),
    );
    _commitProjectChange(
      current.project.copyWith(nodes: [...current.project.nodes, node]),
      selectNodeId: id,
    );
  }

  void addImageLayer(String imagePath, {String name = 'Image Layer'}) {
    final current = state;
    if (current == null || current.project.nodes.length >= 16) return;
    final id = 'img_${_uuid.v4().substring(0, 8)}';
    final total = current.project.timing.totalDurationSec;
    final node = CompositionLayer(
      id: id,
      name: name,
      type: LayerType.image,
      width: 0.52,
      height: 0.34,
      zIndex: _nextZIndex(current.project),
      endTimeSec: total,
      animation: const AnimationConfig(entranceId: 'zoom_in'),
      imageData: ImageLayerData(imagePath: imagePath),
    );
    _commitProjectChange(
      current.project.copyWith(nodes: [...current.project.nodes, node]),
      selectNodeId: id,
    );
  }

  void addSvgLayer({
    String? assetPath,
    String? svgContent,
    String? builtinId,
    String name = 'Vector Graphic',
  }) {
    final current = state;
    if (current == null || current.project.nodes.length >= 16) return;
    final id = 'svg_${_uuid.v4().substring(0, 8)}';
    final total = current.project.timing.totalDurationSec;
    final node = CompositionLayer(
      id: id,
      name: name,
      type: LayerType.svg,
      width: 0.32,
      height: 0.32,
      zIndex: _nextZIndex(current.project),
      endTimeSec: total,
      animation: const AnimationConfig(entranceId: 'rotate_in'),
      svgData: SvgLayerData(
        assetPath: assetPath,
        svgContent: svgContent,
        builtinId: builtinId,
      ),
    );
    _commitProjectChange(
      current.project.copyWith(nodes: [...current.project.nodes, node]),
      selectNodeId: id,
    );
  }

  void addGroupLayer() {
    final current = state;
    if (current == null || current.project.nodes.length >= 16) return;
    final id = 'grp_${_uuid.v4().substring(0, 8)}';
    final total = current.project.timing.totalDurationSec;
    final node = CompositionLayer(
      id: id,
      name: 'Group ${current.project.nodes.where((n) => n.type == LayerType.group).length + 1}',
      type: LayerType.group,
      zIndex: _nextZIndex(current.project),
      endTimeSec: total,
    );
    _commitProjectChange(
      current.project.copyWith(nodes: [...current.project.nodes, node]),
      selectNodeId: id,
    );
  }

  void duplicateSelectedNode() {
    final current = state;
    if (current == null || current.project.nodes.length >= 16) return;
    final src = current.activeNode;
    final newId = '${src.type.name}_${_uuid.v4().substring(0, 8)}';
    final copy = src.copyWith(
      id: newId,
      name: '${src.name} Copy',
      x: (src.x + 0.04).clamp(0.08, 0.92),
      y: (src.y + 0.04).clamp(0.08, 0.92),
      zIndex: _nextZIndex(current.project),
    );
    _commitProjectChange(
      current.project.copyWith(nodes: [...current.project.nodes, copy]),
      selectNodeId: newId,
    );
  }

  void removeSelectedNode() {
    final current = state;
    if (current == null || current.project.nodes.length <= 1) return;
    final targetId = current.activeNode.id;
    final remaining = current.project.nodes
        .where((n) => n.id != targetId)
        .map((n) => n.parentId == targetId ? n.copyWith(clearParent: true) : n)
        .toList();
    if (remaining.isEmpty) return;
    _commitProjectChange(
      current.project.copyWith(nodes: remaining),
      selectNodeId: remaining.first.id,
    );
  }

  void removeActiveLayer() => removeSelectedNode();

  void toggleNodeVisibility(String id) {
    final current = state;
    if (current == null) return;
    final nodes = current.project.nodes
        .map((n) => n.id == id ? n.copyWith(visible: !n.visible) : n)
        .toList();
    _commitProjectChange(current.project.copyWith(nodes: nodes));
  }

  void toggleNodeLock(String id) {
    final current = state;
    if (current == null) return;
    final nodes = current.project.nodes
        .map((n) => n.id == id ? n.copyWith(locked: !n.locked) : n)
        .toList();
    _commitProjectChange(current.project.copyWith(nodes: nodes));
  }

  void moveNodeZOrder(String id, int direction) {
    final current = state;
    if (current == null) return;
    final sorted = List<CompositionLayer>.from(current.project.sortedNodes);
    final idx = sorted.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    final target = (idx + direction).clamp(0, sorted.length - 1);
    if (target == idx) return;
    final item = sorted.removeAt(idx);
    sorted.insert(target, item);
    final reindexed = [
      for (int i = 0; i < sorted.length; i++) sorted[i].copyWith(zIndex: i),
    ];
    _commitProjectChange(current.project.copyWith(nodes: reindexed));
  }

  void alignSelected(Alignment alignment) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    final nextX = alignment.x < 0 ? 0.22 : (alignment.x > 0 ? 0.78 : 0.5);
    final nextY = alignment.y < 0 ? 0.2 : (alignment.y > 0 ? 0.8 : 0.5);
    updateSelectedNode(node.copyWith(x: nextX, y: nextY));
  }

  void updateAnimation(AnimationConfig animation, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    final nextNodes = current.project.nodes
        .map((n) => n.id == node.id ? n.copyWith(animation: animation) : n)
        .toList();
    final next = current.project.copyWith(
      nodes: nextNodes,
      animation: node.id == current.project.nodes.first.id
          ? animation
          : current.project.animation,
    );
    if (transient) {
      beginTransientEdit();
      applyTransientProject(next);
    } else {
      _commitProjectChange(next);
    }
  }

  void upsertKeyframe(AnimatableProperty prop, Keyframe kf) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    final existing = node.trackFor(prop) ??
        PropertyTrack(property: prop, keyframes: const []);
    updateSelectedNode(node.upsertTrack(existing.upsertKeyframe(kf)));
  }

  void removeKeyframe(AnimatableProperty prop, String keyframeId) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    final existing = node.trackFor(prop);
    if (existing == null) return;
    updateSelectedNode(node.upsertTrack(existing.removeKeyframe(keyframeId)));
  }

  void copyKeyframe(Keyframe kf) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(copiedKeyframe: kf);
  }

  void pasteKeyframe(AnimatableProperty prop, double timeSec) {
    final current = state;
    final copied = current?.copiedKeyframe;
    if (current == null || copied == null) return;
    upsertKeyframe(
      prop,
      copied.copyWith(
        id: 'kf_${_uuid.v4().substring(0, 8)}',
        timeSec: timeSec,
      ),
    );
  }

  void addEffect(EffectType type) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    final fx = EffectItem(
      id: 'fx_${_uuid.v4().substring(0, 8)}',
      type: type,
    );
    updateSelectedNode(node.copyWith(effects: [...node.effects, fx]));
  }

  void updateEffect(EffectItem item, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    final nextEffects =
        node.effects.map((e) => e.id == item.id ? item : e).toList();
    updateSelectedNode(
      node.copyWith(effects: nextEffects),
      transient: transient,
    );
  }

  void removeEffect(String id) {
    final current = state;
    if (current == null) return;
    final node = current.activeNode;
    updateSelectedNode(
      node.copyWith(
        effects: node.effects.where((e) => e.id != id).toList(),
      ),
    );
  }

  void updateMask(MaskConfig mask, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    updateSelectedNode(
      current.activeNode.copyWith(mask: mask),
      transient: transient,
    );
  }

  void updateMotionPath(MotionPathConfig path, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    updateSelectedNode(
      current.activeNode.copyWith(motionPath: path),
      transient: transient,
    );
  }

  void updateBackground(BackgroundConfig background, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final next = current.project.copyWith(background: background);
    if (transient) {
      beginTransientEdit();
      applyTransientProject(next);
    } else {
      _commitProjectChange(next);
    }
    if (background.type != BackgroundType.image) {
      state = state?.copyWith(clearWarning: true);
    }
  }

  void updateTiming(TimingConfig timing, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final norm = timing.normalized();
    // Sync primary node's timing when global timing changes for smooth UX
    final nodes = current.project.nodes.map((n) {
      if (n.id == current.activeNode.id || current.project.nodes.length == 1) {
        return n.copyWith(
          endTimeSec: n.endTimeSec > norm.totalDurationSec ||
                  n.endTimeSec == current.project.timing.totalDurationSec
              ? norm.totalDurationSec
              : n.endTimeSec,
          entranceDurationSec: norm.entranceDurationSec,
          exitDurationSec: norm.exitDurationSec,
          delaySec: norm.delaySec,
        );
      }
      return n;
    }).toList();

    final next = current.project.copyWith(timing: norm, nodes: nodes);
    if (transient) {
      beginTransientEdit();
      applyTransientProject(next);
    } else {
      _commitProjectChange(next);
    }
  }

  void renameProject(String name) {
    final current = state;
    if (current == null) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _commitProjectChange(current.project.copyWith(name: trimmed));
  }

  void toggleSafeGuides() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(showSafeGuides: !current.showSafeGuides);
  }

  void toggleGrid() {
    final current = state;
    if (current == null) return;
    _commitProjectChange(
      current.project.copyWith(gridEnabled: !current.project.gridEnabled),
    );
  }

  void toggleSnapToGrid() {
    final current = state;
    if (current == null) return;
    _commitProjectChange(
      current.project.copyWith(snapToGrid: !current.project.snapToGrid),
    );
  }

  void toggleSelectionHandles() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(
      showSelectionHandles: !current.showSelectionHandles,
    );
  }

  void setPreviewScale(double scale) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(previewScale: scale.clamp(0.4, 1.0));
  }

  void dismissAssetWarning() {
    final current = state;
    if (current == null) return;
    state = current.copyWith(clearWarning: true);
  }

  void undo() {
    final current = state;
    if (current == null || !current.canUndo) return;
    _transientBaseline = null;
    final nextHistory = current.history.undo();
    final exists = nextHistory.current.nodes
        .any((n) => n.id == current.selectedNodeId);
    state = current.copyWith(
      history: nextHistory,
      selectedNodeId: exists
          ? current.selectedNodeId
          : (nextHistory.current.nodes.isNotEmpty
              ? nextHistory.current.nodes.first.id
              : null),
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void redo() {
    final current = state;
    if (current == null || !current.canRedo) return;
    _transientBaseline = null;
    final nextHistory = current.history.redo();
    final exists = nextHistory.current.nodes
        .any((n) => n.id == current.selectedNodeId);
    state = current.copyWith(
      history: nextHistory,
      selectedNodeId: exists
          ? current.selectedNodeId
          : (nextHistory.current.nodes.isNotEmpty
              ? nextHistory.current.nodes.first.id
              : null),
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(
      const Duration(milliseconds: AppConstants.autosaveDebounceMs),
      saveNow,
    );
  }

  Future<void> saveNow() async {
    _autosaveTimer?.cancel();
    final current = state;
    if (current == null) return;
    state = current.copyWith(isSaving: true);
    try {
      await ref
          .read(projectListProvider.notifier)
          .saveUpdatedProject(current.project);
      if (state != null) {
        state = state!.copyWith(isSaving: false, hasUnsavedChanges: false);
      }
    } catch (_) {
      if (state != null) {
        state = state!.copyWith(isSaving: false);
      }
    }
  }
}
