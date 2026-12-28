import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
export '../../../../core/providers/app_providers.dart'
    show currentUserIdProvider;

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl();
});

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final repository = ref.watch(settingsRepositoryProvider);
    final userId = ref.watch(currentUserIdProvider);

    if (userId == null) {
      return const AppSettings(userId: '');
    }

    final settings = await repository.getSettings(userId);
    final resolvedSettings = settings ?? AppSettings(userId: userId);

    ref.read(appThemeModeProvider.notifier).setThemeModeFromString(
          resolvedSettings.themeMode,
        );

    return resolvedSettings;
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    if (newSettings.userId.isEmpty) return;

    state = await AsyncValue.guard(() async {
      final repository = ref.read(settingsRepositoryProvider);
      await repository.updateSettings(newSettings);

      ref.read(appThemeModeProvider.notifier).setThemeModeFromString(
            newSettings.themeMode,
          );

      return newSettings;
    });
  }

  Future<void> toggleNotifications(bool enabled) async {
    final current = state.value;
    if (current == null) return;

    await updateSettings(
      current.copyWith(notificationsEnabled: enabled),
    );
  }

  Future<void> toggleEmailNotifications(bool enabled) async {
    final current = state.value;
    if (current == null) return;

    await updateSettings(
      current.copyWith(emailNotificationsEnabled: enabled),
    );
  }

  Future<void> togglePushNotifications(bool enabled) async {
    final current = state.value;
    if (current == null) return;

    await updateSettings(
      current.copyWith(pushNotificationsEnabled: enabled),
    );
  }

  Future<void> updateThemeMode(String themeMode) async {
    final current = state.value;
    if (current == null) return;

    await updateSettings(current.copyWith(themeMode: themeMode));
  }
}
