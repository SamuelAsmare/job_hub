import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'core/constants/app_constants.dart';
import 'core/config/app_environment.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

const bool useFirebaseEmulators = bool.fromEnvironment(
  'USE_FIREBASE_EMULATORS',
  defaultValue: false,
);

const String emulatorHost = '10.0.2.2';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final androidBuildEnvironment =
      defaultTargetPlatform == TargetPlatform.android
          ? await const MethodChannel('com.smny.job_hub/environment')
              .invokeMethod<String>('getEnvironment')
          : null;
  if (defaultTargetPlatform == TargetPlatform.android &&
      androidBuildEnvironment == null) {
    throw StateError('Unable to determine the Android build flavor.');
  }
  AppEnvironment.validate(androidBuildEnvironment: androidBuildEnvironment);

  await Firebase.initializeApp(
    options: defaultTargetPlatform == TargetPlatform.android &&
            !(AppEnvironment.isDevelopment &&
                AppEnvironment.useFirebaseEmulators)
        ? null
        : DefaultFirebaseOptions.currentPlatform,
  );

  if (useFirebaseEmulators) {
    await FirebaseAuth.instance.useAuthEmulator(
      emulatorHost,
      9099,
    );

    FirebaseFirestore.instance.useFirestoreEmulator(
      emulatorHost,
      8080,
    );

    debugPrint('Firebase Auth Emulator: $emulatorHost:9099');
    debugPrint('Firestore Emulator: $emulatorHost:8080');
  }

  runApp(
    const ProviderScope(
      child: JobHubApp(),
    ),
  );
}

/// Root widget for the JobHub application.
///
/// Connects Riverpod state ([appRouterProvider], [appThemeModeProvider]) with
/// [MaterialApp.router] and [AppTheme].
class JobHubApp extends ConsumerWidget {
  const JobHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(appThemeModeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
