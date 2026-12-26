import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/domain/engine/history_stack.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';
import 'package:typemotion/state/project_list_notifier.dart';
import 'package:typemotion/state/providers.dart';

class EditorState {
  final HistoryStack<Project> history;
  final int activeLayerIndex;
  final bool showSafeGuides;
  final bool isSaving;
  final bool hasUnsavedChanges;
  final String? missingAssetWarning;

  const EditorState({
    required this.history,
    this.activeLayerIndex = 0,
    this.showSafeGuides = false,
    this.isSaving = false,
    this.hasUnsavedChanges = false,
    this.missingAssetWarning,
  });

  Project get project => history.current;

  TextLayer get activeLayer {
    final layers = project.layers;
    if (layers.isEmpty) return const TextLayer(id: 'layer_1');
    final idx = activeLayerIndex.clamp(0, layers.length - 1);
    return layers[idx];
  }

  bool get canUndo => history.canUndo;
  bool get canRedo => history.canRedo;

  EditorState copyWith({
    HistoryStack<Project>? history,
    int? activeLayerIndex,
    bool? showSafeGuides,
    bool? isSaving,
    bool? hasUnsavedChanges,
    String? missingAssetWarning,
    bool clearWarning = false,
  }) {
    return EditorState(
      history: history ?? this.history,
      activeLayerIndex: activeLayerIndex ?? this.activeLayerIndex,
      showSafeGuides: showSafeGuides ?? this.showSafeGuides,
      isSaving: isSaving ?? this.isSaving,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      missingAssetWarning: clearWarning
          ? null
          : (missingAssetWarning ?? this.missingAssetWarning),
    );
  }
}

final editorProvider = NotifierProvider<EditorNotifier, EditorState?>(
  EditorNotifier.new,
);

class EditorNotifier extends Notifier<EditorState?> {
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

    // Set state synchronously before any async checks so EditorScreen
    // immediately receives the loaded project without a null frame.
    state = EditorState(
      history: HistoryStack.initial(
        project,
        maxDepth: AppConstants.maxUndoHistory,
        equals: (a, b) => a.contentEquals(b),
      ),
      showSafeGuides: showSafeGuides,
    );

    if (project.background.type == BackgroundType.image &&
        project.background.imagePath != null) {
      final exists = await ref
          .read(assetManagerProvider)
          .assetExists(project.background.imagePath);
      if (!exists && state?.project.id == project.id) {
        state = state?.copyWith(
          missingAssetWarning:
              'Background image file is missing on device. Re-pick an image or switch background.',
        );
      }
    }
  }

  void _commitProjectChange(Project updated) {
    final current = state;
    if (current == null) return;
    final stamped = updated.copyWith(updatedAt: DateTime.now());
    state = current.copyWith(
      history: current.history.push(stamped),
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  /// Starts a continuous gesture (slider / drag) so intermediate frames don't spam undo history.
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

  void updateActiveLayer(TextLayer updated, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final layers = List<TextLayer>.from(current.project.layers);
    final idx = current.activeLayerIndex.clamp(0, layers.length - 1);
    if (layers.isEmpty) {
      layers.add(updated);
    } else {
      layers[idx] = updated;
    }
    final nextProject = current.project.copyWith(layers: layers);
    if (transient) {
      beginTransientEdit();
      applyTransientProject(nextProject);
    } else {
      _commitProjectChange(nextProject);
    }
  }

  void addTextLayer() {
    final current = state;
    if (current == null || current.project.layers.length >= 4) return;
    final layers = List<TextLayer>.from(current.project.layers);
    final newIdx = layers.length;
    layers.add(
      TextLayer(
        id: 'layer_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Subtitle Line',
        fontFamily: 'Inter',
        fontSize: 48,
        fontWeight: 500,
        y: (0.68 + newIdx * 0.05).clamp(0.2, 0.85),
      ),
    );
    final stamped = current.project
        .copyWith(layers: layers, updatedAt: DateTime.now());
    state = current.copyWith(
      history: current.history.push(stamped),
      activeLayerIndex: newIdx,
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void selectLayer(int index) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(
      activeLayerIndex: index.clamp(0, current.project.layers.length - 1),
    );
  }

  void removeActiveLayer() {
    final current = state;
    if (current == null || current.project.layers.length <= 1) return;
    final layers = List<TextLayer>.from(current.project.layers)
      ..removeAt(current.activeLayerIndex);
    final nextIdx = current.activeLayerIndex.clamp(0, layers.length - 1);
    final stamped = current.project
        .copyWith(layers: layers, updatedAt: DateTime.now());
    state = current.copyWith(
      history: current.history.push(stamped),
      activeLayerIndex: nextIdx,
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void updateAnimation(AnimationConfig animation, {bool transient = false}) {
    final current = state;
    if (current == null) return;
    final next = current.project.copyWith(animation: animation);
    if (transient) {
      beginTransientEdit();
      applyTransientProject(next);
    } else {
      _commitProjectChange(next);
    }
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
    final next = current.project.copyWith(timing: timing.normalized());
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
    final safeIdx = current.activeLayerIndex
        .clamp(0, nextHistory.current.layers.length - 1);
    state = current.copyWith(
      history: nextHistory,
      activeLayerIndex: safeIdx,
      hasUnsavedChanges: true,
    );
    _scheduleAutosave();
  }

  void redo() {
    final current = state;
    if (current == null || !current.canRedo) return;
    _transientBaseline = null;
    final nextHistory = current.history.redo();
    final safeIdx = current.activeLayerIndex
        .clamp(0, nextHistory.current.layers.length - 1);
    state = current.copyWith(
      history: nextHistory,
      activeLayerIndex: safeIdx,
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
      await ref.read(projectListProvider.notifier).saveUpdatedProject(
            current.project,
          );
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
