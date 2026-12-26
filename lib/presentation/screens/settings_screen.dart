import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/constants/app_constants.dart';
import 'package:typemotion/core/constants/canvas_presets.dart';
import 'package:typemotion/core/constants/font_catalog.dart';
import 'package:typemotion/core/theme/app_colors.dart';
import 'package:typemotion/core/theme/app_typography.dart';
import 'package:typemotion/domain/models/app_settings.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/state/providers.dart';
import 'package:typemotion/state/settings_notifier.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  ({int assetsBytes, int exportsBytes, int tempBytes})? _usage;

  @override
  void initState() {
    super.initState();
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    final usage =
        await ref.read(assetManagerProvider).calculateStorageUsage();
    if (mounted) {
      setState(() => _usage = usage);
    }
  }

  String _fmtMb(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _clearTemp() async {
    final freed =
        await ref.read(assetManagerProvider).clearTemporaryFiles();
    await _loadUsage();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cleared ${_fmtMb(freed)} of temporary cache.'),
      ),
    );
  }

  void _showLicensesDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bundled Font Licenses'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: ListView.separated(
            itemCount: FontCatalog.all.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (_, i) {
              final f = FontCatalog.all[i];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(f.displayName, style: AppTypography.headingSmall),
                subtitle: Text(
                  '${f.category.label} · ${f.license}',
                  style: AppTypography.bodySmall,
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Studio Settings')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (settings) {
          void update(AppSettings next) {
            ref.read(settingsProvider.notifier).updateSettings(next);
          }

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text('EXPORT DEFAULTS', style: AppTypography.labelSmall),
              const SizedBox(height: 10),
              _SettingsTile(
                title: 'Default Resolution',
                trailing: DropdownButton<ExportResolution>(
                  value: settings.defaultResolution,
                  underline: const SizedBox.shrink(),
                  dropdownColor: AppColors.surfaceElevated,
                  items: ExportResolution.values
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.label),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) update(settings.copyWith(defaultResolution: v));
                  },
                ),
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                title: 'Default Quality',
                trailing: DropdownButton<ExportQuality>(
                  value: settings.defaultQuality,
                  underline: const SizedBox.shrink(),
                  dropdownColor: AppColors.surfaceElevated,
                  items: ExportQuality.values
                      .map((q) => DropdownMenuItem(
                            value: q,
                            child: Text(q.label),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) update(settings.copyWith(defaultQuality: v));
                  },
                ),
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                title: 'Default Frame Rate',
                trailing: DropdownButton<int>(
                  value: settings.defaultFps,
                  underline: const SizedBox.shrink(),
                  dropdownColor: AppColors.surfaceElevated,
                  items: AppConstants.supportedFrameRates
                      .map((fps) => DropdownMenuItem(
                            value: fps,
                            child: Text('$fps FPS'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) update(settings.copyWith(defaultFps: v));
                  },
                ),
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                title: 'Default Aspect Ratio',
                trailing: DropdownButton<String>(
                  value: settings.defaultAspectPresetId,
                  underline: const SizedBox.shrink(),
                  dropdownColor: AppColors.surfaceElevated,
                  items: CanvasPresets.all
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.name} (${p.aspectLabel})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      update(settings.copyWith(defaultAspectPresetId: v));
                    }
                  },
                ),
              ),
              const SizedBox(height: 24),
              Text('STUDIO EXPERIENCE', style: AppTypography.labelSmall),
              const SizedBox(height: 10),
              _SettingsTile(
                title: 'Haptic Feedback',
                subtitle: 'Subtle tactile clicks for timeline & controls',
                trailing: Switch(
                  value: settings.hapticsEnabled,
                  onChanged: (v) => update(settings.copyWith(hapticsEnabled: v)),
                ),
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                title: 'Safe-Area Guides by Default',
                subtitle: 'Show margin guides when opening compositions',
                trailing: Switch(
                  value: settings.showSafeAreaDefault,
                  onChanged: (v) =>
                      update(settings.copyWith(showSafeAreaDefault: v)),
                ),
              ),
              const SizedBox(height: 24),
              Text('LOCAL STORAGE', style: AppTypography.labelSmall),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    _StorageRow(
                      label: 'Project Assets',
                      value: _usage == null ? '...' : _fmtMb(_usage!.assetsBytes),
                    ),
                    const SizedBox(height: 8),
                    _StorageRow(
                      label: 'Exported Media',
                      value:
                          _usage == null ? '...' : _fmtMb(_usage!.exportsBytes),
                    ),
                    const SizedBox(height: 8),
                    _StorageRow(
                      label: 'Temporary Scratch',
                      value: _usage == null ? '...' : _fmtMb(_usage!.tempBytes),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _clearTemp,
                        icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                        label: const Text('Clear Temporary Files'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('PRIVACY & ABOUT', style: AppTypography.labelSmall),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('TypeMotion', style: AppTypography.headingSmall),
                        const Spacer(),
                        Text(
                          'v${AppConstants.appVersion}',
                          style: AppTypography.numericMono,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '100% Offline Architecture. TypeMotion has no servers, no telemetry, no accounts, and never transmits your text, images, or exported videos off your device.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _showLicensesDialog,
                      child: const Text('View Bundled Font Licenses'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget trailing;

  const _SettingsTile({
    required this.title,
    this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.headingSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppTypography.bodySmall),
                ],
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _StorageRow extends StatelessWidget {
  final String label;
  final String value;

  const _StorageRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const Spacer(),
        Text(value, style: AppTypography.numericMono),
      ],
    );
  }
}
