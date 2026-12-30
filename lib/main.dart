import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'firebase_options.dart';
import 'core/constants/app_constants.dart';
import 'core/config/app_environment.dart';
import 'core/network/api_client.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/data/datasources/auth_firebase_data_source.dart';
import 'features/authentication/data/repositories/auth_repository_impl.dart';
import 'features/authentication/domain/models/user.dart' as domain;
import 'features/authentication/presentation/providers/auth_provider.dart';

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

  if (AppEnvironment.useFirebaseEmulators) {
    final host = AppEnvironment.firebaseEmulatorHost;
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    FirebaseStorage.instance.useStorageEmulator(host, 9199);
  }

  domain.User? restoredUser;
  final firebaseUser = FirebaseAuth.instance.currentUser;
  if (firebaseUser != null) {
    final cachedUser = await readCachedAuthUser();
    if (cachedUser != null && cachedUser.id == firebaseUser.uid) {
      restoredUser = cachedUser;
    } else {
      try {
        restoredUser = await AuthRepositoryImpl(
          AuthFirebaseDataSource(),
          ApiClient(),
        ).getCurrentUser();
        if (restoredUser != null) {
          await saveCachedAuthUser(restoredUser);
        }
      } catch (_) {
        // Background restore in JobHubApp will retry once the backend wakes.
      }
    }
  }

  final initialSession = restoredUser == null
      ? const AppSessionState()
      : AppSessionState(
          userId: restoredUser.id,
          role: restoredUser.role == domain.UserRole.employer
              ? UserRole.employer
              : UserRole.jobSeeker,
          isAuthenticated: true,
        );

  runApp(
    ProviderScope(
      overrides: [
        initialAuthUserProvider.overrideWithValue(restoredUser),
        initialAppSessionProvider.overrideWithValue(initialSession),
      ],
      child: const JobHubApp(),
    ),
  );
}

/// Root widget for the JobHub application.
///
/// Connects Riverpod state ([appRouterProvider], [appThemeModeProvider]) with
/// [MaterialApp.router] and [AppTheme].
class JobHubApp extends ConsumerStatefulWidget {
  const JobHubApp({super.key});

  @override
  ConsumerState<JobHubApp> createState() => _JobHubAppState();
}

class _JobHubAppState extends ConsumerState<JobHubApp> {
  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null) {
      Future.microtask(
        () => ref.read(authProvider.notifier).restoreSession(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
