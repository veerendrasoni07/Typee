import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typemotion/core/utils/haptics.dart';
import 'package:typemotion/domain/models/app_settings.dart';
import 'package:typemotion/state/providers.dart';

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final loaded = await ref.read(settingsRepositoryProvider).load();
    Haptics.enabled = loaded.hapticsEnabled;
    return loaded;
  }

  Future<void> updateSettings(AppSettings updated) async {
    Haptics.enabled = updated.hapticsEnabled;
    state = AsyncValue.data(updated);
    await ref.read(settingsRepositoryProvider).save(updated);
  }
}
