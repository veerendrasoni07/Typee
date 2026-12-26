import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/core/constants/canvas_presets.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/background_config.dart';
import 'package:typemotion/presentation/screens/editor_screen.dart';
import 'package:typemotion/presentation/widgets/common/color_picker_sheet.dart';
import 'package:typemotion/state/editor_notifier.dart';
import 'package:typemotion/state/playback_notifier.dart';
import 'package:typemotion/state/project_list_notifier.dart';
import 'package:typemotion/state/settings_notifier.dart';

class NewProjectScreen extends ConsumerStatefulWidget {
  const NewProjectScreen({super.key});

  @override
  ConsumerState<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends ConsumerState<NewProjectScreen> {
  final _nameController = TextEditingController(text: 'Untitled Motion');
  final _widthController = TextEditingController(text: '1080');
  final _heightController = TextEditingController(text: '1920');

  String _selectedPresetId = 'story';
  bool _isCustom = false;
  int _selectedFps = 30;
  BackgroundConfig _background = const BackgroundConfig();
  String? _dimensionError;
  bool _creating = false;

  static const List<({String label, BackgroundConfig config})> _bgChoices = [
    (
      label: 'Midnight Violet',
      config: BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF0F0C1D, 0xFF221342, 0xFF09090D],
        gradientAngleDeg: 135,
      ),
    ),
    (
      label: 'Obsidian',
      config: BackgroundConfig(
        type: BackgroundType.solid,
        solidColorValue: 0xFF0A0A0E,
      ),
    ),
    (
      label: 'Cobalt Mist',
      config: BackgroundConfig(
        type: BackgroundType.linearGradient,
        gradientColors: [0xFF0A1124, 0xFF1D3557, 0xFF0A0A10],
        gradientAngleDeg: 150,
      ),
    ),
    (
      label: 'Warm Ivory',
      config: BackgroundConfig(
        type: BackgroundType.solid,
        solidColorValue: 0xFFF3EFE6,
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider).asData?.value;
    if (settings != null) {
      _selectedPresetId = settings.defaultAspectPresetId;
      _selectedFps = settings.defaultFps;
      final preset = CanvasPresets.all.firstWhere(
        (p) => p.id == _selectedPresetId,
        orElse: () => CanvasPresets.story,
      );
      _widthController.text = '${preset.width}';
      _heightController.text = '${preset.height}';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _selectPreset(CanvasPreset preset) {
    Haptics.selection();
    setState(() {
      _isCustom = false;
      _selectedPresetId = preset.id;
      _widthController.text = '${preset.width}';
      _heightController.text = '${preset.height}';
      _dimensionError = null;
    });
  }

  void _validateCustom() {
    final w = int.tryParse(_widthController.text.trim());
    final h = int.tryParse(_heightController.text.trim());
    if (w == null || h == null) {
      setState(() => _dimensionError = 'Enter valid integer dimensions.');
      return;
    }
    setState(() {
      _dimensionError = CanvasPresets.validateDimensions(w, h);
    });
  }

  Future<void> _createProject() async {
    if (_creating) return;
    final w = int.tryParse(_widthController.text.trim()) ?? 0;
    final h = int.tryParse(_heightController.text.trim()) ?? 0;
    final err = CanvasPresets.validateDimensions(w, h);
    if (err != null) {
      setState(() => _dimensionError = err);
      return;
    }

    setState(() => _creating = true);
    Haptics.medium();

    try {
      final settings = ref.read(settingsProvider).asData?.value;
      final project =
          await ref.read(projectListProvider.notifier).createProject(
                name: _nameController.text,
                width: w,
                height: h,
                background: _background,
                fps: _selectedFps,
              );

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
    } catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create project: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Composition'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text('PROJECT NAME', style: AppTypography.labelSmall),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              maxLength: 48,
              decoration: const InputDecoration(
                hintText: 'Enter project title',
                counterText: '',
              ),
            ),
            const SizedBox(height: 24),
            Text('CANVAS ASPECT RATIO', style: AppTypography.labelSmall),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                ...CanvasPresets.all.map((preset) {
                  final selected = !_isCustom && _selectedPresetId == preset.id;
                  return _AspectCard(
                    title: preset.name,
                    subtitle: '${preset.width} × ${preset.height}',
                    badge: preset.aspectLabel,
                    aspectRatio: preset.aspectRatio,
                    selected: selected,
                    onTap: () => _selectPreset(preset),
                  );
                }),
                _AspectCard(
                  title: 'Custom',
                  subtitle: '360 – 1920 px',
                  badge: 'W × H',
                  aspectRatio: 1.0,
                  selected: _isCustom,
                  onTap: () {
                    Haptics.selection();
                    setState(() {
                      _isCustom = true;
                      _selectedPresetId = 'custom';
                    });
                    _validateCustom();
                  },
                ),
              ],
            ),
            if (_isCustom) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _widthController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Width (px)',
                      ),
                      onChanged: (_) => _validateCustom(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _heightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Height (px)',
                      ),
                      onChanged: (_) => _validateCustom(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Even dimensions up to 1920×1080 (or 1080×1920) ensure reliable hardware H.264 export.',
                style: AppTypography.bodySmall,
              ),
              if (_dimensionError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _dimensionError!,
                  style:
                      AppTypography.bodySmall.copyWith(color: AppColors.error),
                ),
              ],
            ],
            const SizedBox(height: 24),
            Text('INITIAL BACKGROUND', style: AppTypography.labelSmall),
            const SizedBox(height: 10),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _bgChoices.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  if (idx == _bgChoices.length) {
                    return GestureDetector(
                      onTap: () async {
                        final picked = await ColorPickerSheet.show(
                          context,
                          initialColor: Color(_background.solidColorValue),
                          title: 'Custom Background Color',
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _background = BackgroundConfig(
                              type: BackgroundType.solid,
                              solidColorValue: picked.toARGB32(),
                            );
                          });
                        }
                      },
                      child: Container(
                        width: 96,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.colorize_rounded, size: 18),
                            const SizedBox(height: 4),
                            Text('Custom', style: AppTypography.bodySmall),
                          ],
                        ),
                      ),
                    );
                  }

                  final item = _bgChoices[idx];
                  final selected = _background == item.config;
                  final BoxDecoration dec;
                  if (item.config.type == BackgroundType.solid) {
                    dec = BoxDecoration(
                      color: Color(item.config.solidColorValue),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryBright
                            : AppColors.border,
                        width: selected ? 2 : 1,
                      ),
                    );
                  } else {
                    dec = BoxDecoration(
                      gradient: LinearGradient(
                        colors:
                            item.config.gradientColors.map(Color.new).toList(),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryBright
                            : AppColors.border,
                        width: selected ? 2 : 1,
                      ),
                    );
                  }

                  return GestureDetector(
                    onTap: () {
                      Haptics.selection();
                      setState(() => _background = item.config);
                    },
                    child: Container(
                      width: 112,
                      padding: const EdgeInsets.all(8),
                      decoration: dec,
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.label,
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Text('FRAME RATE', style: AppTypography.labelSmall),
            const SizedBox(height: 10),
            Row(
              children: AppConstants.supportedFrameRates.map((fps) {
                final selected = _selectedFps == fps;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: fps == AppConstants.supportedFrameRates.last
                          ? 0
                          : 8,
                    ),
                    child: GestureDetector(
                      onTap: () {
                        Haptics.selection();
                        setState(() => _selectedFps = fps);
                      },
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$fps FPS',
                          style: AppTypography.numericMono.copyWith(
                            color: selected
                                ? AppColors.primaryBright
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed:
                    (_dimensionError != null || _creating) ? null : _createProject,
                icon: _creating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(_creating ? 'Creating...' : 'Create Project'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AspectCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final double aspectRatio;
  final bool selected;
  final VoidCallback onTap;

  const _AspectCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.aspectRatio,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              height: 36,
              child: Center(
                child: AspectRatio(
                  aspectRatio: aspectRatio.clamp(0.5, 2.0),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryBright
                            : AppColors.textSecondary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.headingSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    badge,
                    style: AppTypography.numericMono.copyWith(
                      fontSize: 10,
                      color: selected
                          ? AppColors.primaryBright
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
