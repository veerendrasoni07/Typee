import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/composition_layer.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/template_item.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';
import 'package:typemotion/state/providers.dart';
import 'package:uuid/uuid.dart';

final projectListProvider =
    AsyncNotifierProvider<ProjectListNotifier, List<Project>>(
  ProjectListNotifier.new,
);

class ProjectListNotifier extends AsyncNotifier<List<Project>> {
  static const _uuid = Uuid();

  @override
  Future<List<Project>> build() async {
    return ref.read(projectRepositoryProvider).loadAllProjects();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(projectRepositoryProvider).loadAllProjects(),
    );
  }

  Future<Project> createProject({
    required String name,
    required int width,
    required int height,
    required BackgroundConfig background,
    required int fps,
  }) async {
    final repo = ref.read(projectRepositoryProvider);
    final now = DateTime.now();
    final safeName = await _uniqueName(
      name.trim().isEmpty ? 'Untitled Composition' : name.trim(),
    );

    final project = Project(
      id: _uuid.v4(),
      name: safeName,
      createdAt: now,
      updatedAt: now,
      width: width,
      height: height,
      layers: const [TextLayer(id: 'layer_1')],
      animation: const AnimationConfig(),
      background: background,
      timing: TimingConfig(fps: fps).normalized(),
    );

    await repo.saveProject(project);
    await refresh();
    return project;
  }

  Future<Project> createFromTemplate(TemplateItem template) async {
    final repo = ref.read(projectRepositoryProvider);
    final now = DateTime.now();
    final safeName = await _uniqueName(template.name);
    final normTiming = template.timing.normalized();

    final primaryNode = CompositionLayer.fromTextLayer(
      template.textLayer,
      zIndex: template.extraNodes.length,
      animation: template.animation,
      endTimeSec: normTiming.totalDurationSec,
      entranceDurationSec: normTiming.entranceDurationSec,
      exitDurationSec: normTiming.exitDurationSec,
      delaySec: normTiming.delaySec,
    );

    final project = Project(
      id: _uuid.v4(),
      name: safeName,
      createdAt: now,
      updatedAt: now,
      width: template.width,
      height: template.height,
      nodes: [...template.extraNodes, primaryNode],
      animation: template.animation,
      background: template.background,
      timing: normTiming,
      templateId: template.id,
    );

    await repo.saveProject(project);
    await refresh();
    return project;
  }

  Future<void> saveUpdatedProject(Project project) async {
    await ref.read(projectRepositoryProvider).saveProject(project);
    await refresh();
  }

  Future<void> renameProject(Project project, String newName) async {
    await ref.read(projectRepositoryProvider).renameProject(project, newName);
    await refresh();
  }

  Future<Project> duplicateProject(Project project) async {
    final copy =
        await ref.read(projectRepositoryProvider).duplicateProject(project);
    await refresh();
    return copy;
  }

  Future<void> deleteProject(String projectId) async {
    await ref.read(projectRepositoryProvider).deleteProject(projectId);
    await refresh();
  }

  Future<String> _uniqueName(String base) async {
    final existing = await ref.read(projectRepositoryProvider).loadAllProjects();
    final names = existing.map((p) => p.name.toLowerCase()).toSet();
    if (!names.contains(base.toLowerCase())) return base;
    int i = 2;
    while (names.contains('$base $i'.toLowerCase())) {
      i++;
    }
    return '$base $i';
  }
}
