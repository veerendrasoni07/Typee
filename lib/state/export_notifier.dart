import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/domain/models/export_config.dart';
import 'package:typemotion/domain/models/export_record.dart';
import 'package:typemotion/domain/models/project.dart';
import 'package:typemotion/platform/mp4_export_service.dart';
import 'package:typemotion/state/providers.dart';

final exportHistoryProvider =
    AsyncNotifierProvider<ExportHistoryNotifier, List<ExportRecord>>(
  ExportHistoryNotifier.new,
);

class ExportHistoryNotifier extends AsyncNotifier<List<ExportRecord>> {
  @override
  Future<List<ExportRecord>> build() async {
    return ref.read(exportRepositoryProvider).loadHistory();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(exportRepositoryProvider).loadHistory(),
    );
  }

  Future<void> deleteRecord(String id) async {
    await ref.read(exportRepositoryProvider).deleteRecord(id);
    await refresh();
  }
}

enum ExportPhase { idle, running, success, cancelled, failed }

class ExportJobState {
  final ExportPhase phase;
  final double progress;
  final String statusMessage;
  final ExportRecord? result;
  final String? errorMessage;

  const ExportJobState({
    this.phase = ExportPhase.idle,
    this.progress = 0.0,
    this.statusMessage = '',
    this.result,
    this.errorMessage,
  });

  bool get isRunning => phase == ExportPhase.running;
}

final exportJobProvider = NotifierProvider<ExportJobNotifier, ExportJobState>(
  ExportJobNotifier.new,
);

class ExportJobNotifier extends Notifier<ExportJobState> {
  ExportCancellationToken? _token;

  @override
  ExportJobState build() {
    ref.onDispose(() {
      _token?.cancel();
    });
    return const ExportJobState();
  }

  Future<void> startExport(Project project, ExportConfig config) async {
    if (state.isRunning) return;

    final token = ExportCancellationToken();
    _token = token;
    state = const ExportJobState(
      phase: ExportPhase.running,
      progress: 0.0,
      statusMessage: 'Starting export...',
    );

    try {
      final record = await ref.read(exportCoordinatorProvider).runExport(
            project: project,
            config: config,
            token: token,
            onProgress: (progress, status) {
              if (!token.isCancelled) {
                state = ExportJobState(
                  phase: ExportPhase.running,
                  progress: progress,
                  statusMessage: status,
                );
              }
            },
          );

      if (token.isCancelled) {
        state = const ExportJobState(
          phase: ExportPhase.cancelled,
          statusMessage: 'Export cancelled.',
        );
        return;
      }

      await ref.read(exportHistoryProvider.notifier).refresh();
      state = ExportJobState(
        phase: ExportPhase.success,
        progress: 1.0,
        statusMessage: 'Export saved successfully',
        result: record,
      );
    } on ExportCancelledException {
      state = const ExportJobState(
        phase: ExportPhase.cancelled,
        statusMessage: 'Export cancelled.',
      );
    } catch (e) {
      state = ExportJobState(
        phase: ExportPhase.failed,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (_token == token) {
        _token = null;
      }
    }
  }

  void cancelExport() {
    _token?.cancel();
  }

  void reset() {
    _token?.cancel();
    _token = null;
    state = const ExportJobState();
  }
}
