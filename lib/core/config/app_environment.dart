import 'package:flutter/foundation.dart';

abstract final class AppEnvironment {
  static const name = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );
  static const useFirebaseEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );
  static const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _firebaseEmulatorHost =
      String.fromEnvironment('FIREBASE_EMULATOR_HOST');

  static bool get isDevelopment => name == 'development';

  static String get apiBaseUrl {
    if (_apiBaseUrl.trim().isNotEmpty) return _apiBaseUrl;
    if (isDevelopment) {
      return 'http://10.0.2.2:5001/jobhub-smny/us-central1/api';
    }
    throw StateError(
      'Production API_BASE_URL is not configured. '
      'Pass --dart-define=API_BASE_URL=<production API URL>.',
    );
  }

  static String get firebaseEmulatorHost {
    if (_firebaseEmulatorHost.trim().isNotEmpty) {
      return _firebaseEmulatorHost;
    }
    return defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
  }

  static void validate({String? androidBuildEnvironment}) {
    if (name != 'development' && name != 'production') {
      throw StateError('APP_ENV must be "development" or "production".');
    }
    if (androidBuildEnvironment != null && androidBuildEnvironment != name) {
      throw StateError(
        'APP_ENV=$name does not match the Android '
        '$androidBuildEnvironment flavor.',
      );
    }
    if (useFirebaseEmulators && !isDevelopment) {
      throw StateError(
        'Firebase emulators are only allowed with APP_ENV=development.',
      );
    }
  }
}
