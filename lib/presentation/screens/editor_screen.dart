import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/template_item.dart';
import 'package:typemotion/presentation/widgets/composition_preview.dart';
import 'package:typemotion/presentation/widgets/editor/animation_panel.dart';
import 'package:typemotion/presentation/widgets/editor/background_panel.dart';
import 'package:typemotion/presentation/widgets/editor/editor_top_bar.dart';
import 'package:typemotion/presentation/widgets/editor/effects_panel.dart';
import 'package:typemotion/presentation/widgets/editor/layers_panel.dart';
import 'package:typemotion/presentation/widgets/editor/mask_panel.dart';
import 'package:typemotion/presentation/widgets/editor/shape_style_panel.dart';
import 'package:typemotion/presentation/widgets/editor/style_panel.dart';
import 'package:typemotion/presentation/widgets/editor/text_panel.dart';
import 'package:typemotion/presentation/widgets/editor/timing_panel.dart';
import 'package:typemotion/presentation/widgets/export/export_progress_dialog.dart';
import 'package:typemotion/presentation/widgets/export/export_sheet.dart';
import 'package:typemotion/state/editor_notifier.dart';
import 'package:typemotion/state/export_notifier.dart';
import 'package:typemotion/state/playback_notifier.dart';
import 'package:typemotion/state/providers.dart';
import 'package:typemotion/state/settings_notifier.dart';

enum _EditorTab {
  text('Edit', Icons.edit_outlined),
  layers('Layers', Icons.layers_outlined),
  style('Style', Icons.palette_outlined),
  animation('Animate', Icons.auto_awesome_rounded),
  effects('Effects', Icons.auto_fix_high_rounded),
  mask('Mask', Icons.crop_free_rounded),
  background('Backdrop', Icons.gradient_rounded),
  timing('Timeline', Icons.view_timeline_outlined);

  final String label;
  final IconData icon;
  const _EditorTab(this.label, this.icon);
}

class EditorScreen extends ConsumerStatefulWidget {
  final Project? initialProject;

  const EditorScreen({super.key, this.initialProject});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen>
    with WidgetsBindingObserver {
  _EditorTab _activeTab = _EditorTab.text;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initial = widget.initialProject;
    if (initial != null) {
      Future.microtask(() {
        if (!mounted) return;
        final current = ref.read(editorProvider);
        if (current == null || current.project.id != initial.id) {
          final settings = ref.read(settingsProvider).asData?.value;
          ref.read(editorProvider.notifier).openProject(
                initial,
                showSafeGuides: settings?.showSafeAreaDefault ?? false,
              );
          ref.read(playbackProvider.notifier).resetForProject(initial.timing);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      ref.read(playbackProvider.notifier).pause();
      ref.read(editorProvider.notifier).saveNow();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _handleBack() async {
    ref.read(playbackProvider.notifier).pause();
    await ref.read(editorProvider.notifier).saveNow();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _showRenameDialog(String currentName) async {
    final controller = TextEditingController(text: currentName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Composition'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 48,
          decoration: const InputDecoration(counterText: ''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.trim().isNotEmpty) {
      ref.read(editorProvider.notifier).renameProject(result);
    }
  }

  Future<void> _showSaveTemplateDialog(Project project) async {
    final ctrl = TextEditingController(text: '${project.name} Template');
    TemplateCategory cat = TemplateCategory.minimal;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Save as Reusable Template'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(labelText: 'Template Name'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TemplateCategory>(
                initialValue: cat,
                decoration: const InputDecoration(labelText: 'Category'),
                dropdownColor: AppColors.surfaceElevated,
                items: TemplateCategory.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => cat = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save Template'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && ctrl.text.trim().isNotEmpty) {
      await ref.read(templateRepositoryProvider).saveAsTemplate(
            project: project,
            name: ctrl.text.trim(),
            category: cat,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved to My Templates')),
        );
      }
    }
    ctrl.dispose();
  }

  Future<void> _openExportSheet() async {
    final editor = ref.read(editorProvider);
    if (editor == null) return;
    ref.read(playbackProvider.notifier).pause();
    await ref.read(editorProvider.notifier).saveNow();
    if (!mounted) return;

    final playback = ref.read(playbackProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ExportSheet(
        project: editor.project,
        currentTimeSec: playback.currentTimeSec,
        onStartExport: _executeExport,
      ),
    );
  }

  Future<void> _executeExport(ExportConfig config) async {
    final editor = ref.read(editorProvider);
    if (editor == null || !mounted) return;

    ref.read(exportJobProvider.notifier).reset();
    ref.read(exportJobProvider.notifier).startExport(editor.project, config);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ExportProgressDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorProvider);
    final playback = ref.watch(playbackProvider);

    if (editorState == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Studio')),
        body: const Center(child: Text('No project loaded.')),
      );
    }

    final project = editorState.project;
    final activeNode = editorState.activeNode;
    final activeLayer = editorState.activeLayer;
    final editorNotifier = ref.read(editorProvider.notifier);
    final playbackNotifier = ref.read(playbackProvider.notifier);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 100;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.editorCanvasBackdrop,
        body: SafeArea(
          child: Column(
            children: [
              EditorTopBar(
                projectName: project.name,
                canUndo: editorState.canUndo,
                canRedo: editorState.canRedo,
                isPlaying: playback.isPlaying,
                showSafeGuides: editorState.showSafeGuides,
                isSaving: editorState.isSaving,
                onBack: _handleBack,
                onRename: () => _showRenameDialog(project.name),
                onUndo: () {
                  Haptics.light();
                  editorNotifier.undo();
                },
                onRedo: () {
                  Haptics.light();
                  editorNotifier.redo();
                },
                onToggleGuides: () {
                  Haptics.selection();
                  editorNotifier.toggleSafeGuides();
                },
                onTogglePreview: () {
                  Haptics.light();
                  playbackNotifier
                      .togglePlayPause(project.timing.totalDurationSec);
                },
                onExport: _openExportSheet,
              ),

              if (editorState.missingAssetWarning != null)
                MaterialBanner(
                  backgroundColor: AppColors.surfaceElevated,
                  content: Text(
                    editorState.missingAssetWarning!,
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.warning),
                  ),
                  actions: [
                    TextButton(
                      onPressed: editorNotifier.dismissAssetWarning,
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),

              // Main Preview Area
              Expanded(
                flex: keyboardOpen ? 3 : 5,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Stack(
                    children: [
                      CompositionPreview(
                        project: project,
                        currentTimeSec: playback.currentTimeSec,
                        isPlaying: playback.isPlaying,
                        showSafeGuides: editorState.showSafeGuides,
                        selectedLayerId: (!playback.isPlaying &&
                                editorState.showSelectionHandles)
                            ? activeNode.id
                            : null,
                        previewScale: editorState.previewScale,
                        onTick: (dt) => playbackNotifier.tick(
                          dt,
                          project.timing.totalDurationSec,
                        ),
                        onTapLayer: (id) {
                          Haptics.selection();
                          editorNotifier.selectNode(id);
                        },
                        onDragStart: activeNode.locked
                            ? null
                            : editorNotifier.beginTransientEdit,
                        onDragDelta: activeNode.locked
                            ? null
                            : (dx, dy) {
                                double nextX =
                                    (activeNode.x + dx).clamp(0.05, 0.95);
                                double nextY =
                                    (activeNode.y + dy).clamp(0.05, 0.95);
                                if (project.snapToGrid) {
                                  if ((nextX - 0.5).abs() < 0.016) nextX = 0.5;
                                  if ((nextY - 0.5).abs() < 0.016) nextY = 0.5;
                                }
                                editorNotifier.updateSelectedNode(
                                  activeNode.copyWith(x: nextX, y: nextY),
                                  transient: true,
                                );
                              },
                        onDragEnd: activeNode.locked
                            ? null
                            : editorNotifier.endTransientEdit,
                      ),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${playback.currentTimeSec.toStringAsFixed(2)}s · ${project.dimensionsLabel} · ${activeNode.name}',
                            style: AppTypography.numericMono
                                .copyWith(fontSize: 10),
                          ),
                        ),
                      ),
                      // Studio canvas options button
                      Positioned(
                        right: 4,
                        top: 4,
                        child: PopupMenuButton<String>(
                          icon: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              size: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          color: AppColors.surfaceElevated,
                          onSelected: (v) {
                            switch (v) {
                              case 'grid':
                                editorNotifier.toggleGrid();
                              case 'snap':
                                editorNotifier.toggleSnapToGrid();
                              case 'handles':
                                editorNotifier.toggleSelectionHandles();
                              case 'q_high':
                                editorNotifier.setPreviewScale(1.0);
                              case 'q_med':
                                editorNotifier.setPreviewScale(0.65);
                              case 'save_tpl':
                                _showSaveTemplateDialog(project);
                            }
                          },
                          itemBuilder: (_) => [
                            CheckedPopupMenuItem(
                              value: 'grid',
                              checked: project.gridEnabled,
                              child: const Text('Canvas Grid'),
                            ),
                            CheckedPopupMenuItem(
                              value: 'snap',
                              checked: project.snapToGrid,
                              child: const Text('Snap to Center'),
                            ),
                            CheckedPopupMenuItem(
                              value: 'handles',
                              checked: editorState.showSelectionHandles,
                              child: const Text('Selection Handles'),
                            ),
                            const PopupMenuDivider(),
                            CheckedPopupMenuItem(
                              value: 'q_high',
                              checked: editorState.previewScale > 0.8,
                              child: const Text('Preview: Full Quality'),
                            ),
                            CheckedPopupMenuItem(
                              value: 'q_med',
                              checked: editorState.previewScale <= 0.8,
                              child: const Text('Preview: Performance Mode'),
                            ),
                            const PopupMenuDivider(),
                            const PopupMenuItem(
                              value: 'save_tpl',
                              child: Text('Save as Template'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Editing Dock
              Expanded(
                flex: keyboardOpen ? 7 : 5,
                child: Material(
                  color: AppColors.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    side: BorderSide(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      // Horizontally scrollable tab strip (zero overflow on any width)
                      Container(
                        height: 56,
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.borderSubtle),
                          ),
                        ),
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          children: _EditorTab.values.map((tab) {
                            final selected = _activeTab == tab;
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                Haptics.selection();
                                setState(() => _activeTab = tab);
                              },
                              child: SizedBox(
                                width: 64,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      tab.icon,
                                      size: 19,
                                      color: selected
                                          ? AppColors.primaryBright
                                          : AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      tab.label,
                                      style: AppTypography.labelSmall.copyWith(
                                        fontSize: 10,
                                        color: selected
                                            ? AppColors.primaryBright
                                            : AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 160),
                          child: switch (_activeTab) {
                            _EditorTab.text => activeNode.type == LayerType.text
                                ? TextEditorPanel(
                                    key: const ValueKey('tab_text'),
                                    layers: project.layers,
                                    activeLayerIndex: project.layers
                                        .indexWhere((l) => l.id == activeNode.id)
                                        .clamp(
                                          0,
                                          project.layers.isEmpty
                                              ? 0
                                              : project.layers.length - 1,
                                        ),
                                    onUpdateLayer: (l) =>
                                        editorNotifier.updateActiveLayer(l),
                                    onSelectLayer: (idx) {
                                      if (idx < project.layers.length) {
                                        editorNotifier.selectNode(
                                          project.layers[idx].id,
                                        );
                                      }
                                    },
                                    onAddLayer: editorNotifier.addTextLayer,
                                    onRemoveLayer:
                                        editorNotifier.removeActiveLayer,
                                  )
                                : NodeInspectorPanel(
                                    key: ValueKey('tab_node_${activeNode.id}'),
                                    projectId: project.id,
                                    node: activeNode,
                                    assetManager:
                                        ref.read(assetManagerProvider),
                                    onUpdate: (n, {transient = false}) =>
                                        editorNotifier.updateSelectedNode(
                                      n,
                                      transient: transient,
                                    ),
                                    onTransientEnd:
                                        editorNotifier.endTransientEdit,
                                  ),
                            _EditorTab.layers => LayersPanel(
                                key: const ValueKey('tab_layers'),
                                projectId: project.id,
                                nodes: project.nodes,
                                selectedNodeId: activeNode.id,
                                assetManager: ref.read(assetManagerProvider),
                                onSelectNode: editorNotifier.selectNode,
                                onAddText: editorNotifier.addTextLayer,
                                onAddShape: editorNotifier.addShapeLayer,
                                onAddImage: (p) =>
                                    editorNotifier.addImageLayer(p),
                                onAddSvg: ({
                                  assetPath,
                                  svgContent,
                                  builtinId,
                                  name = 'Vector Graphic',
                                }) =>
                                    editorNotifier.addSvgLayer(
                                  assetPath: assetPath,
                                  svgContent: svgContent,
                                  builtinId: builtinId,
                                  name: name,
                                ),
                                onAddGroup: editorNotifier.addGroupLayer,
                                onDuplicateSelected:
                                    editorNotifier.duplicateSelectedNode,
                                onRemoveSelected:
                                    editorNotifier.removeSelectedNode,
                                onToggleVisibility:
                                    editorNotifier.toggleNodeVisibility,
                                onToggleLock: editorNotifier.toggleNodeLock,
                                onMoveZOrder: editorNotifier.moveNodeZOrder,
                                onUpdateNode: (n) =>
                                    editorNotifier.updateSelectedNode(n),
                                onAlignSelected: editorNotifier.alignSelected,
                              ),
                            _EditorTab.style => activeNode.type ==
                                    LayerType.text
                                ? StylePanel(
                                    key: const ValueKey('tab_style'),
                                    layer: activeLayer,
                                    onUpdate: (l, {transient = false}) =>
                                        editorNotifier.updateActiveLayer(
                                      l,
                                      transient: transient,
                                    ),
                                    onTransientEnd:
                                        editorNotifier.endTransientEdit,
                                  )
                                : NodeInspectorPanel(
                                    key: ValueKey('tab_style_${activeNode.id}'),
                                    projectId: project.id,
                                    node: activeNode,
                                    assetManager:
                                        ref.read(assetManagerProvider),
                                    onUpdate: (n, {transient = false}) =>
                                        editorNotifier.updateSelectedNode(
                                      n,
                                      transient: transient,
                                    ),
                                    onTransientEnd:
                                        editorNotifier.endTransientEdit,
                                  ),
                            _EditorTab.animation => AnimationPanel(
                                key: const ValueKey('tab_animation'),
                                node: activeNode,
                                currentTimeSec: playback.currentTimeSec,
                                copiedKeyframe: editorState.copiedKeyframe,
                                onUpdate: (a, {transient = false}) =>
                                    editorNotifier.updateAnimation(
                                  a,
                                  transient: transient,
                                ),
                                onUpdateNode: (n) =>
                                    editorNotifier.updateSelectedNode(n),
                                onUpsertKeyframe: editorNotifier.upsertKeyframe,
                                onRemoveKeyframe: editorNotifier.removeKeyframe,
                                onCopyKeyframe: editorNotifier.copyKeyframe,
                                onPasteKeyframe: editorNotifier.pasteKeyframe,
                                onSeek: (t) => playbackNotifier.seek(
                                  t,
                                  project.timing.totalDurationSec,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                                onPreviewRestart: playbackNotifier.restart,
                              ),
                            _EditorTab.effects => EffectsPanel(
                                key: const ValueKey('tab_effects'),
                                effects: activeNode.effects,
                                onAddEffect: editorNotifier.addEffect,
                                onUpdateEffect: (fx, {transient = false}) =>
                                    editorNotifier.updateEffect(
                                  fx,
                                  transient: transient,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                                onRemoveEffect: editorNotifier.removeEffect,
                              ),
                            _EditorTab.mask => MaskPanel(
                                key: const ValueKey('tab_mask'),
                                projectId: project.id,
                                mask: activeNode.mask,
                                assetManager: ref.read(assetManagerProvider),
                                onUpdate: (m, {transient = false}) =>
                                    editorNotifier.updateMask(
                                  m,
                                  transient: transient,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                              ),
                            _EditorTab.background => BackgroundPanel(
                                key: const ValueKey('tab_background'),
                                projectId: project.id,
                                config: project.background,
                                assetManager: ref.read(assetManagerProvider),
                                onUpdate: (b, {transient = false}) =>
                                    editorNotifier.updateBackground(
                                  b,
                                  transient: transient,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                              ),
                            _EditorTab.timing => TimingPanel(
                                key: const ValueKey('tab_timing'),
                                timing: project.timing,
                                nodes: project.nodes,
                                activeNode: activeNode,
                                currentTimeSec: playback.currentTimeSec,
                                isPlaying: playback.isPlaying,
                                loop: playback.loop,
                                onTogglePlay: () =>
                                    playbackNotifier.togglePlayPause(
                                  project.timing.totalDurationSec,
                                ),
                                onRestart: playbackNotifier.restart,
                                onStepFrames: (d) =>
                                    playbackNotifier.stepFrames(
                                  d,
                                  project.timing.fps,
                                  project.timing.totalDurationSec,
                                ),
                                onToggleLoop: playbackNotifier.toggleLoop,
                                onSeek: (sec) => playbackNotifier.seek(
                                  sec,
                                  project.timing.totalDurationSec,
                                ),
                                onSelectNode: editorNotifier.selectNode,
                                onUpdateNode: (n, {transient = false}) =>
                                    editorNotifier.updateSelectedNode(
                                  n,
                                  transient: transient,
                                ),
                                onUpdateTiming: (t, {transient = false}) =>
                                    editorNotifier.updateTiming(
                                  t,
                                  transient: transient,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                              ),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
