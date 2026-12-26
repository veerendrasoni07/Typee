import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/data/template_repository.dart';
import 'package:typemotion/domain/engine/template_catalog.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/template_item.dart';
import 'package:typemotion/presentation/screens/editor_screen.dart';
import 'package:typemotion/presentation/widgets/common/project_thumbnail.dart';
import 'package:typemotion/state/editor_notifier.dart';
import 'package:typemotion/state/playback_notifier.dart';
import 'package:typemotion/state/project_list_notifier.dart';
import 'package:typemotion/state/providers.dart';
import 'package:typemotion/state/settings_notifier.dart';
import 'package:uuid/uuid.dart';

class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  TemplateCategory? _selectedCategory;
  bool _opening = false;
  List<UserTemplateRecord> _userTemplates = const [];
  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _loadUserTemplates();
  }

  Future<void> _loadUserTemplates() async {
    final list =
        await ref.read(templateRepositoryProvider).loadUserTemplates();
    if (mounted) {
      setState(() => _userTemplates = list);
    }
  }

  Future<void> _useTemplate(TemplateItem tpl) async {
    if (_opening) return;
    _opening = true;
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
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EditorScreen(initialProject: project),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _useUserTemplate(UserTemplateRecord rec) async {
    if (_opening) return;
    _opening = true;
    try {
      Haptics.medium();
      final now = DateTime.now();
      final project = rec.projectSnapshot.copyWith(
        id: _uuid.v4(),
        name: '${rec.name} Copy',
        createdAt: now,
        updatedAt: now,
      );
      await ref.read(projectListProvider.notifier).saveUpdatedProject(project);
      final settings = ref.read(settingsProvider).asData?.value;
      await ref.read(editorProvider.notifier).openProject(
            project,
            showSafeGuides: settings?.showSafeAreaDefault ?? false,
          );
      ref.read(playbackProvider.notifier).resetForProject(project.timing);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EditorScreen(initialProject: project),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final templates = TemplateCatalog.byCategory(_selectedCategory);
    final filteredUser = _selectedCategory == null
        ? _userTemplates
        : _userTemplates
            .where((u) => u.category == _selectedCategory)
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Design Templates'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _CategoryChip(
                  label: 'All (${TemplateCatalog.all.length})',
                  selected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                ...TemplateCategory.values.map((cat) {
                  return _CategoryChip(
                    label: cat.label,
                    selected: _selectedCategory == cat,
                    onTap: () => setState(() => _selectedCategory = cat),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filteredUser.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('MY SAVED TEMPLATES', style: AppTypography.labelSmall),
              ),
            ),
            SizedBox(
              height: 146,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filteredUser.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, idx) {
                  final u = filteredUser[idx];
                  return GestureDetector(
                    onTap: () => _useUserTemplate(u),
                    child: Container(
                      width: 112,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: ProjectThumbnail(
                                project: u.projectSnapshot,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: Text(
                              u.name,
                              style: AppTypography.headingSmall.copyWith(fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.72,
              ),
              itemCount: templates.length,
              itemBuilder: (context, idx) {
                final tpl = templates[idx];
                final normT = tpl.timing;
                final previewProject = Project(
                  id: tpl.id,
                  name: tpl.name,
                  createdAt: DateTime(2026),
                  updatedAt: DateTime(2026),
                  width: tpl.width,
                  height: tpl.height,
                  nodes: [
                    ...tpl.extraNodes,
                    CompositionLayer.fromTextLayer(
                      tpl.textLayer,
                      zIndex: tpl.extraNodes.length,
                      animation: tpl.animation,
                      endTimeSec: normT.totalDurationSec,
                      entranceDurationSec: normT.entranceDurationSec,
                      exitDurationSec: normT.exitDurationSec,
                      delaySec: normT.delaySec,
                    ),
                  ],
                  animation: tpl.animation,
                  background: tpl.background,
                  timing: normT,
                  templateId: tpl.id,
                );

                return GestureDetector(
                  onTap: () => _useTemplate(tpl),
                  child: Container(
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
                            padding: const EdgeInsets.all(8),
                            child: ProjectThumbnail(
                              project: previewProject,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tpl.name,
                                style: AppTypography.headingSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${tpl.category.label} · ${tpl.width}×${tpl.height}',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11,
                                ),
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
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          Haptics.selection();
          onTap();
        },
        selectedColor: AppColors.primary.withValues(alpha: 0.22),
        backgroundColor: AppColors.surfaceElevated,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        labelStyle: AppTypography.bodySmall.copyWith(
          color: selected ? AppColors.primaryBright : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}
