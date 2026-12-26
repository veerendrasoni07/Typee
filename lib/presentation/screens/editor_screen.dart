import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/presentation/widgets/composition_preview.dart';
import 'package:typemotion/presentation/widgets/editor/animation_panel.dart';
import 'package:typemotion/presentation/widgets/editor/background_panel.dart';
import 'package:typemotion/presentation/widgets/editor/editor_top_bar.dart';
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
  text('Text', Icons.text_fields_rounded),
  style('Style', Icons.palette_outlined),
  animation('Animate', Icons.auto_awesome_rounded),
  background('Backdrop', Icons.layers_outlined),
  timing('Timing', Icons.schedule_rounded);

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
    // Kick off export and open progress dialog immediately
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
    final activeLayer = editorState.activeLayer;
    final editorNotifier = ref.read(editorProvider.notifier);
    final playbackNotifier = ref.read(playbackProvider.notifier);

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
                flex: MediaQuery.viewInsetsOf(context).bottom > 100 ? 3 : 5,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Stack(
                    children: [
                      CompositionPreview(
                        project: project,
                        currentTimeSec: playback.currentTimeSec,
                        isPlaying: playback.isPlaying,
                        showSafeGuides: editorState.showSafeGuides,
                        onTick: (dt) => playbackNotifier.tick(
                          dt,
                          project.timing.totalDurationSec,
                        ),
                        onDragStart: editorNotifier.beginTransientEdit,
                        onDragDelta: (dx, dy) {
                          double nextX = (activeLayer.x + dx).clamp(0.08, 0.92);
                          double nextY = (activeLayer.y + dy).clamp(0.08, 0.92);
                          if ((nextX - 0.5).abs() < 0.015) nextX = 0.5;
                          if ((nextY - 0.5).abs() < 0.015) nextY = 0.5;
                          editorNotifier.updateActiveLayer(
                            activeLayer.copyWith(x: nextX, y: nextY),
                            transient: true,
                          );
                        },
                        onDragEnd: editorNotifier.endTransientEdit,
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
                            '${playback.currentTimeSec.toStringAsFixed(2)}s · ${project.dimensionsLabel}',
                            style: AppTypography.numericMono
                                .copyWith(fontSize: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Editing Dock
              Expanded(
                flex: MediaQuery.viewInsetsOf(context).bottom > 100 ? 7 : 5,
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(color: AppColors.border),
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Bottom panel tab strip
                      Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.borderSubtle),
                          ),
                        ),
                        child: Row(
                          children: _EditorTab.values.map((tab) {
                            final selected = _activeTab == tab;
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  Haptics.selection();
                                  setState(() => _activeTab = tab);
                                },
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
                                        fontSize: 10.5,
                                        color: selected
                                            ? AppColors.primaryBright
                                            : AppColors.textSecondary,
                                      ),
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
                          duration: const Duration(milliseconds: 180),
                          child: switch (_activeTab) {
                            _EditorTab.text => TextEditorPanel(
                                key: const ValueKey('tab_text'),
                                layers: project.layers,
                                activeLayerIndex: editorState.activeLayerIndex,
                                onUpdateLayer: (l) =>
                                    editorNotifier.updateActiveLayer(l),
                                onSelectLayer: editorNotifier.selectLayer,
                                onAddLayer: editorNotifier.addTextLayer,
                                onRemoveLayer: editorNotifier.removeActiveLayer,
                              ),
                            _EditorTab.style => StylePanel(
                                key: const ValueKey('tab_style'),
                                layer: activeLayer,
                                onUpdate: (l, {transient = false}) =>
                                    editorNotifier.updateActiveLayer(
                                  l,
                                  transient: transient,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                              ),
                            _EditorTab.animation => AnimationPanel(
                                key: const ValueKey('tab_animation'),
                                config: project.animation,
                                onUpdate: (a, {transient = false}) =>
                                    editorNotifier.updateAnimation(
                                  a,
                                  transient: transient,
                                ),
                                onTransientEnd: editorNotifier.endTransientEdit,
                                onPreviewRestart: playbackNotifier.restart,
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
                                currentTimeSec: playback.currentTimeSec,
                                isPlaying: playback.isPlaying,
                                loop: playback.loop,
                                onTogglePlay: () =>
                                    playbackNotifier.togglePlayPause(
                                  project.timing.totalDurationSec,
                                ),
                                onRestart: playbackNotifier.restart,
                                onToggleLoop: playbackNotifier.toggleLoop,
                                onSeek: (sec) => playbackNotifier.seek(
                                  sec,
                                  project.timing.totalDurationSec,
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
