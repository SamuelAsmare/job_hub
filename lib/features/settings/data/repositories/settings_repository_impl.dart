import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({
    Map<String, AppSettings>? initialData,
  }) : _initialData = Map<String, AppSettings>.from(initialData ?? {});

  final Map<String, AppSettings> _initialData;

  static String _storageKey(String userId) => 'jobhub.settings.$userId';

  @override
  Future<AppSettings?> getSettings(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    final storedSettings = preferences.getString(_storageKey(userId));

    if (storedSettings != null) {
      final json = jsonDecode(storedSettings) as Map<String, dynamic>;

      return AppSettings(
        userId: userId,
        notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
        emailNotificationsEnabled:
            json['emailNotificationsEnabled'] as bool? ?? true,
        pushNotificationsEnabled:
            json['pushNotificationsEnabled'] as bool? ?? true,
        themeMode: json['themeMode'] as String? ?? 'light',
      );
    }

    return _initialData[userId] ?? AppSettings(userId: userId);
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();

    final json = {
      'notificationsEnabled': settings.notificationsEnabled,
      'emailNotificationsEnabled': settings.emailNotificationsEnabled,
      'pushNotificationsEnabled': settings.pushNotificationsEnabled,
      'themeMode': settings.themeMode,
    };

    await preferences.setString(
      _storageKey(settings.userId),
      jsonEncode(json),
    );

    _initialData[settings.userId] = settings;
  }
}
