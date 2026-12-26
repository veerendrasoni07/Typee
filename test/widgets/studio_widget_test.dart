import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typemotion/core/theme/app_theme.dart';
import 'package:typemotion/data/template_repository.dart';
import 'package:typemotion/domain/models/app_settings.dart';
import 'package:typemotion/domain/models/animation_preset.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/domain/models/text_layer.dart';
import 'package:typemotion/domain/models/timing_config.dart';
import 'package:typemotion/presentation/screens/editor_screen.dart';
import 'package:typemotion/presentation/screens/home_screen.dart';
import 'package:typemotion/presentation/screens/new_project_screen.dart';
import 'package:typemotion/presentation/screens/templates_screen.dart';
import 'package:typemotion/state/editor_notifier.dart';
import 'package:typemotion/state/project_list_notifier.dart';
import 'package:typemotion/state/providers.dart';
import 'package:typemotion/state/settings_notifier.dart';

class _FakeTemplateRepository extends TemplateRepository {
  @override
  Future<List<UserTemplateRecord>> loadUserTemplates() async => const [];
}

class _FakeProjectListNotifier extends ProjectListNotifier {
  final List<Project> initial;
  _FakeProjectListNotifier(this.initial);

  @override
  Future<List<Project>> build() async => initial;

  @override
  Future<Project> createProject({
    required String name,
    required int width,
    required int height,
    required BackgroundConfig background,
    required int fps,
  }) async {
    final now = DateTime(2026);
    return Project(
      id: 'created_1',
      name: name,
      createdAt: now,
      updatedAt: now,
      width: width,
      height: height,
      layers: const [TextLayer(id: 'l1')],
      animation: const AnimationConfig(),
      background: background,
      timing: TimingConfig(fps: fps),
    );
  }

  @override
  Future<void> saveUpdatedProject(Project project) async {}
}

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  Future<AppSettings> build() async => const AppSettings();
}

void main() {
  void setPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('HomeScreen shows empty state and Create New Project CTA',
      (tester) async {
    setPhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectListProvider
              .overrideWith(() => _FakeProjectListNotifier(const [])),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          templateRepositoryProvider.overrideWithValue(_FakeTemplateRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('TypeMotion'), findsOneWidget);
    expect(find.text('Create New Project'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Your Studio Awaits'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Your Studio Awaits'), findsOneWidget);
  });

  testWidgets('NewProjectScreen validates custom dimensions', (tester) async {
    setPhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectListProvider
              .overrideWith(() => _FakeProjectListNotifier(const [])),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          templateRepositoryProvider.overrideWithValue(_FakeTemplateRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const NewProjectScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Custom'));
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final widthField = find.widgetWithText(TextField, 'Width (px)');
    await tester.ensureVisible(widthField);
    await tester.enterText(widthField, '1081');
    await tester.pumpAndSettle();

    expect(find.textContaining('even numbers'), findsOneWidget);
  });

  testWidgets('TemplatesScreen filters 16 templates by category',
      (tester) async {
    setPhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectListProvider
              .overrideWith(() => _FakeProjectListNotifier(const [])),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          templateRepositoryProvider.overrideWithValue(_FakeTemplateRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const TemplatesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All (16)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Luxury'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Luxury'));
    await tester.pumpAndSettle();

    expect(find.text('Maison Noir'), findsOneWidget);
    expect(find.text('Private Reserve'), findsOneWidget);
  });

  testWidgets(
      'EditorScreen edits text, switches tabs, performs undo/redo, and opens export',
      (tester) async {
    setPhoneViewport(tester);
    final container = ProviderContainer(
      overrides: [
        projectListProvider
            .overrideWith(() => _FakeProjectListNotifier(const [])),
        settingsProvider.overrideWith(_FakeSettingsNotifier.new),
      ],
    );
    addTearDown(container.dispose);

    final sample = Project(
      id: 'edit_1',
      name: 'Test Studio',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      width: 1080,
      height: 1920,
      layers: const [TextLayer(id: 'l1', text: 'Initial Text')],
      animation: const AnimationConfig(),
      background: const BackgroundConfig(),
      timing: const TimingConfig(),
    );
    await container.read(editorProvider.notifier).openProject(sample);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const EditorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test Studio'), findsOneWidget);

    final textField = find.byType(TextField).first;
    await tester.enterText(textField, 'Updated Motion');
    await tester.pump();
    expect(
      container.read(editorProvider)!.activeLayer.text,
      'Updated Motion',
    );

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(
      container.read(editorProvider)!.activeLayer.text,
      'Initial Text',
    );

    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();
    expect(
      container.read(editorProvider)!.activeLayer.text,
      'Updated Motion',
    );

    for (final tabLabel in [
      'Layers',
      'Style',
      'Animate',
      'Effects',
      'Mask',
      'Backdrop',
      'Timeline',
    ]) {
      final tabFinder = find.text(tabLabel);
      await tester.ensureVisible(tabFinder);
      await tester.tap(tabFinder);
      await tester.pumpAndSettle();
    }

    // Scroll tab strip back to Layers and add a Shape layer
    final tabBar = find.byType(ListView).first;
    await tester.drag(tabBar, const Offset(300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shape'));
    await tester.pumpAndSettle();
    expect(container.read(editorProvider)!.project.nodes.length, 2);

    // Add an Effect from Effects tab
    await tester.tap(find.text('Effects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gaussian Blur'));
    await tester.pumpAndSettle();
    expect(
      container.read(editorProvider)!.activeNode.effects.length,
      1,
    );

    // Add a Keyframe from Animate -> Keyframes & Path
    await tester.tap(find.text('Animate').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keyframes & Path'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Key'));
    await tester.pumpAndSettle();
    expect(
      container.read(editorProvider)!.activeNode.tracks,
      isNotEmpty,
    );

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('Export Composition'), findsOneWidget);
    expect(find.text('MP4'), findsOneWidget);
    expect(find.text('GIF'), findsOneWidget);
  });

  testWidgets(
      'Navigation flow Home -> NewProject -> Create Project opens EditorScreen with loaded project',
      (tester) async {
    setPhoneViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectListProvider
              .overrideWith(() => _FakeProjectListNotifier(const [])),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          templateRepositoryProvider.overrideWithValue(_FakeTemplateRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create New Project'));
    await tester.pumpAndSettle();

    expect(find.text('New Composition'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Create Project'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Create Project'));
    await tester.pumpAndSettle();

    expect(find.text('No project loaded.'), findsNothing);
    expect(find.text('Untitled Motion'), findsOneWidget);
    expect(find.text('Export'), findsOneWidget);
  });
}
