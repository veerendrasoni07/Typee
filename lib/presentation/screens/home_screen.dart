import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/engine/animation_engine.dart';
import 'package:typemotion/domain/engine/template_catalog.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/template_item.dart';
import 'package:typemotion/domain/models/timing_config.dart';
import 'package:typemotion/presentation/screens/assets_screen.dart';
import 'package:typemotion/presentation/screens/editor_screen.dart';
import 'package:typemotion/presentation/screens/export_history_screen.dart';
import 'package:typemotion/presentation/screens/new_project_screen.dart';
import 'package:typemotion/presentation/screens/settings_screen.dart';
import 'package:typemotion/presentation/screens/templates_screen.dart';
import 'package:typemotion/presentation/widgets/common/empty_state.dart';
import 'package:typemotion/presentation/widgets/common/project_thumbnail.dart';
import 'package:typemotion/presentation/widgets/editor/preset_mini_preview.dart';
import 'package:typemotion/state/editor_notifier.dart';
import 'package:typemotion/state/playback_notifier.dart';
import 'package:typemotion/state/project_list_notifier.dart';
import 'package:typemotion/state/settings_notifier.dart';

enum _ProjectSort { recent, name }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _openingEditor = false;
  String _searchQuery = '';
  _ProjectSort _sort = _ProjectSort.recent;

  Future<void> _openProject(Project project) async {
    if (_openingEditor) return;
    _openingEditor = true;
    try {
      Haptics.light();
      final settings = ref.read(settingsProvider).asData?.value;
      await ref.read(editorProvider.notifier).openProject(
            project,
            showSafeGuides: settings?.showSafeAreaDefault ?? false,
          );
      ref.read(playbackProvider.notifier).resetForProject(project.timing);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EditorScreen(initialProject: project),
        ),
      );
    } finally {
      _openingEditor = false;
    }
  }

  Future<void> _openTemplate(TemplateItem tpl) async {
    if (_openingEditor) return;
    _openingEditor = true;
    try {
      Haptics.medium();
      final settings = ref.read(settingsProvider).asData?.value;
      final project =
          await ref.read(projectListProvider.notifier).createFromTemplate(tpl);
      await ref.read(editorProvider.notifier).openProject(
            project,
            showSafeGuides: settings?.showSafeAreaDefault ?? false,
          );
      ref.read(playbackProvider.notifier).resetForProject(project.timing);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EditorScreen(initialProject: project),
        ),
      );
    } finally {
      _openingEditor = false;
    }
  }

  Future<void> _startWithPreset(AnimationPresetMeta preset) async {
    if (_openingEditor) return;
    _openingEditor = true;
    try {
      Haptics.medium();
      final settings = ref.read(settingsProvider).asData?.value;
      final created = await ref.read(projectListProvider.notifier).createProject(
            name: '${preset.name} Study',
            width: 1080,
            height: 1920,
            background: const BackgroundConfig(),
            fps: settings?.defaultFps ?? 30,
          );
      final configured = created.copyWith(
        animation: AnimationConfig(
          entranceId: preset.category == AnimationCategory.exit ||
                  preset.category == AnimationCategory.continuous
              ? 'fade_in'
              : preset.id,
          exitId: preset.category == AnimationCategory.exit
              ? preset.id
              : 'fade_out',
          continuousId: preset.category == AnimationCategory.continuous
              ? preset.id
              : 'none',
        ),
        timing: const TimingConfig(
          totalDurationSec: 4.0,
          entranceDurationSec: 0.9,
          exitDurationSec: 0.65,
        ),
      );
      await ref
          .read(projectListProvider.notifier)
          .saveUpdatedProject(configured);
      await ref.read(editorProvider.notifier).openProject(
            configured,
            showSafeGuides: settings?.showSafeAreaDefault ?? false,
          );
      ref.read(playbackProvider.notifier).resetForProject(configured.timing);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EditorScreen(initialProject: configured),
        ),
      );
    } finally {
      _openingEditor = false;
    }
  }

  Future<void> _renameProjectDialog(Project project) async {
    final controller = TextEditingController(text: project.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Project'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 48,
          decoration: const InputDecoration(
            hintText: 'Project title',
            counterText: '',
          ),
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
    if (newName != null && newName.trim().isNotEmpty) {
      await ref
          .read(projectListProvider.notifier)
          .renameProject(project, newName);
    }
  }

  Future<void> _deleteProjectDialog(Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Project?'),
        content: Text(
          'Delete "${project.name}" and its local project assets? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(projectListProvider.notifier).deleteProject(project.id);
    }
  }

  void _openPresetExplorer() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _PresetExplorerSheet(
        onUsePreset: (preset) {
          Navigator.of(ctx).pop();
          _startWithPreset(preset);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectListProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('TypeMotion', style: AppTypography.brandTitle),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Assets',
                      icon: const Icon(Icons.perm_media_outlined, size: 21),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AssetsScreen(),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Export History',
                      icon: const Icon(Icons.video_library_outlined, size: 21),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ExportHistoryScreen(),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Settings',
                      icon: const Icon(Icons.tune_rounded, size: 21),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Create New Project CTA
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: GestureDetector(
                  onTap: () {
                    Haptics.medium();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NewProjectScreen(),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Create New Project',
                                style: AppTypography.headingMedium,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Multi-Layer Motion Studio · 100% Offline',
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Templates Strip
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
                child: Row(
                  children: [
                    Text('TEMPLATES', style: AppTypography.labelSmall),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TemplatesScreen(),
                          ),
                        );
                      },
                      child: const Text('Browse All'),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 176,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: 6,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final tpl = TemplateCatalog.all[idx];
                    final preview = Project(
                      id: tpl.id,
                      name: tpl.name,
                      createdAt: DateTime(2026),
                      updatedAt: DateTime(2026),
                      width: tpl.width,
                      height: tpl.height,
                      layers: [tpl.textLayer],
                      animation: tpl.animation,
                      background: tpl.background,
                      timing: tpl.timing,
                    );

                    return GestureDetector(
                      onTap: () => _openTemplate(tpl),
                      child: Container(
                        width: 124,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: ProjectThumbnail(
                                  project: preview,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tpl.name,
                                    style: AppTypography.headingSmall
                                        .copyWith(fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    tpl.category.label,
                                    style: AppTypography.bodySmall
                                        .copyWith(fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Explore Animation Presets
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'EXPLORE ANIMATION PRESETS',
                        style: AppTypography.labelSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _openPresetExplorer,
                      child: const Text('Preview All'),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: 8,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final preset =
                        AnimationPresetRegistry.allEntranceAndAdvanced[idx];
                    return ActionChip(
                      avatar: const Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: AppColors.primaryBright,
                      ),
                      label: Text(preset.name),
                      backgroundColor: AppColors.surfaceElevated,
                      side: const BorderSide(color: AppColors.border),
                      labelStyle: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                      ),
                      onPressed: () => _startWithPreset(preset),
                    );
                  },
                ),
              ),
            ),

            // Recent Projects Header + Search & Sort
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                child: Row(
                  children: [
                    Text('RECENT PROJECTS', style: AppTypography.labelSmall),
                    const Spacer(),
                    PopupMenuButton<_ProjectSort>(
                      initialValue: _sort,
                      onSelected: (s) => setState(() => _sort = s),
                      color: AppColors.surfaceElevated,
                      child: Row(
                        children: [
                          const Icon(Icons.sort_rounded,
                              size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            _sort == _ProjectSort.recent ? 'Recent' : 'Name',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: _ProjectSort.recent,
                          child: Text('Sort by Recent'),
                        ),
                        PopupMenuItem(
                          value: _ProjectSort.name,
                          child: Text('Sort by Name'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Projects List
            projectsAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (err, _) => SliverToBoxAdapter(
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'Storage Error',
                  subtitle: err.toString(),
                ),
              ),
              data: (projects) {
                if (projects.isEmpty) {
                  return SliverToBoxAdapter(
                    child: EmptyStateView(
                      icon: Icons.auto_awesome_motion_outlined,
                      title: 'Your Studio Awaits',
                      subtitle:
                          'Create a new kinetic typography project or customize a template above.',
                      actionLabel: 'New Project',
                      onAction: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NewProjectScreen(),
                          ),
                        );
                      },
                    ),
                  );
                }

                var filtered = projects
                    .where((p) => p.name
                        .toLowerCase()
                        .contains(_searchQuery.trim().toLowerCase()))
                    .toList();
                if (_sort == _ProjectSort.name) {
                  filtered.sort((a, b) =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      if (idx == 0) {
                        return TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search projects...',
                            prefixIcon: Icon(Icons.search_rounded, size: 19),
                          ),
                          onChanged: (v) => setState(() => _searchQuery = v),
                        );
                      }
                      final project = filtered[idx - 1];
                      final dateStr = DateFormat('MMM d, yyyy · h:mm a')
                          .format(project.updatedAt);

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _openProject(project),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 68,
                                height: 84,
                                child: ProjectThumbnail(
                                  project: project,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      project.name,
                                      style: AppTypography.headingSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${project.dimensionsLabel} · ${project.nodes.length} layer${project.nodes.length == 1 ? "" : "s"} · ${project.timing.totalDurationSec.toStringAsFixed(1)}s',
                                      style: AppTypography.numericMono.copyWith(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      dateStr,
                                      style: AppTypography.bodySmall
                                          .copyWith(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert_rounded,
                                  color: AppColors.textSecondary,
                                ),
                                color: AppColors.surfaceElevated,
                                onSelected: (action) async {
                                  switch (action) {
                                    case 'open':
                                      await _openProject(project);
                                    case 'rename':
                                      await _renameProjectDialog(project);
                                    case 'duplicate':
                                      await ref
                                          .read(projectListProvider.notifier)
                                          .duplicateProject(project);
                                    case 'delete':
                                      await _deleteProjectDialog(project);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'open',
                                    child: Text('Open in Studio'),
                                  ),
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text('Rename'),
                                  ),
                                  PopupMenuItem(
                                    value: 'duplicate',
                                    child: Text('Duplicate'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete',
                                      style: TextStyle(color: AppColors.error),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetExplorerSheet extends StatefulWidget {
  final ValueChanged<AnimationPresetMeta> onUsePreset;

  const _PresetExplorerSheet({required this.onUsePreset});

  @override
  State<_PresetExplorerSheet> createState() => _PresetExplorerSheetState();
}

class _PresetExplorerSheetState extends State<_PresetExplorerSheet> {
  AnimationPresetMeta _selected =
      AnimationPresetRegistry.entrancePresets.first;

  @override
  Widget build(BuildContext context) {
    final all =
        AnimationPresetRegistry.all.where((p) => p.id != 'none').toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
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
              const SizedBox(height: 14),
              Text('Animation Preset Explorer',
                  style: AppTypography.headingMedium),
              const SizedBox(height: 12),
              PresetMiniPreview(preset: _selected),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_selected.name, style: AppTypography.headingSmall),
                        Text(
                          '${_selected.category.label} · ${_selected.description}',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => widget.onUsePreset(_selected),
                    child: const Text('Use Preset'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.9,
                  ),
                  itemCount: all.length,
                  itemBuilder: (_, i) {
                    final p = all[i];
                    final active = p.id == _selected.id;
                    return GestureDetector(
                      onTap: () {
                        Haptics.selection();
                        setState(() => _selected = p);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              p.name,
                              style: AppTypography.headingSmall.copyWith(
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              p.category.label,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
