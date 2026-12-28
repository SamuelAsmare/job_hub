import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:job_hub/core/providers/app_providers.dart';
import 'package:job_hub/core/router/app_router.dart';
import 'package:job_hub/core/router/route_names.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart'
    as auth;
import 'package:job_hub/features/authentication/domain/repositories/auth_repository.dart'
    as auth;
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';
import 'package:job_hub/features/jobs/data/sample_data/sample_jobs.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/domain/repositories/job_repository.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';

class FakeAuthRepository implements auth.AuthRepository {
  @override
  Future<auth.User?> login(String email, String password) async {
    return const auth.User(
      id: 'test-user-001',
      fullName: 'Abebe Kebede',
      email: 'abebe@example.com',
      role: auth.UserRole.jobSeeker,
    );
  }

  @override
  Future<auth.User?> register({
    required String fullName,
    required String email,
    required String password,
    required auth.UserRole role,
  }) async {
    return auth.User(
      id: 'test-user-001',
      fullName: fullName,
      email: email,
      role: role,
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<auth.User?> getCurrentUser() async => null;
}

class _FakeJobRepository implements JobRepository {
  @override
  Future<List<Job>> getJobs() async => sampleJobs;

  @override
  Future<Job?> getJobById(String jobId) async {
    for (final job in sampleJobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  @override
  Future<List<Job>> searchJobs(String query) async {
    final normalizedQuery = query.toLowerCase();
    if (normalizedQuery.isEmpty) return sampleJobs;

    return sampleJobs
        .where(
          (job) =>
              job.title.toLowerCase().contains(normalizedQuery) ||
              job.companyName.toLowerCase().contains(normalizedQuery) ||
              job.location.toLowerCase().contains(normalizedQuery),
        )
        .toList();
  }

  @override
  Future<List<Job>> getJobsByEmployer(String employerId) async =>
      sampleJobs.where((job) => job.employerId == employerId).toList();

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async =>
      sampleJobs
          .where((job) => job.latitude != null && job.longitude != null)
          .toList();
}

Widget _routerTestApp(GoRouter router) {
  return ProviderScope(
    overrides: [
      jobRepositoryProvider.overrideWithValue(_FakeJobRepository()),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  group('AppProviders', () {
    test('appSessionProvider manages signIn, switchRole, and signOut', () {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container.read(appSessionProvider),
        const AppSessionState(),
      );
      expect(container.read(currentUserIdProvider), isNull);
      expect(container.read(currentUserRoleProvider), UserRole.guest);

      expect(
        () => container
            .read(appSessionProvider.notifier)
            .switchRole(UserRole.employer),
        throwsStateError,
      );

      container.read(appSessionProvider.notifier).signIn(
            userId: 'user_098',
            role: UserRole.jobSeeker,
          );
      expect(container.read(currentUserIdProvider), 'user_098');
      expect(container.read(currentUserRoleProvider), UserRole.jobSeeker);

      container.read(appSessionProvider.notifier).switchRole(UserRole.employer);
      expect(container.read(currentUserRoleProvider), UserRole.employer);
      expect(container.read(appSessionProvider).isAuthenticated, isTrue);
      expect(container.read(currentUserIdProvider), 'user_098');

      container.read(appSessionProvider.notifier).signOut();
      expect(container.read(currentUserRoleProvider), UserRole.guest);
      expect(container.read(currentUserIdProvider), isNull);
      expect(container.read(appSessionProvider).isAuthenticated, isFalse);

      container.read(appSessionProvider.notifier).signIn(
            userId: 'user_099',
            role: UserRole.jobSeeker,
          );
      expect(container.read(currentUserIdProvider), 'user_099');
      expect(container.read(currentUserRoleProvider), UserRole.jobSeeker);
    });

    test('appThemeModeProvider updates from ThemeMode and string values', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(appThemeModeProvider), ThemeMode.light);

      container
          .read(appThemeModeProvider.notifier)
          .setThemeModeFromString('dark');
      expect(container.read(appThemeModeProvider), ThemeMode.dark);

      container
          .read(appThemeModeProvider.notifier)
          .setThemeModeFromString('system');
      expect(container.read(appThemeModeProvider), ThemeMode.system);

      container
          .read(appThemeModeProvider.notifier)
          .setThemeMode(ThemeMode.light);
      expect(container.read(appThemeModeProvider), ThemeMode.light);
    });
  });

  group('RouteNames & AppRouter', () {
    test('typed path builders format dynamic segments correctly', () {
      expect(RouteNames.jobDetailsPath('job_42'), '/jobs/job_42');
      expect(RouteNames.applyJobPath('job_42'), '/jobs/job_42/apply');
      expect(
        RouteNames.startConversationPath('job_42'),
        '/jobs/job_42/message',
      );
      expect(
        RouteNames.vacancyDetailsPath('vac_7'),
        '/employer/vacancies/vac_7',
      );
      expect(
        RouteNames.applicantsPath('vac_7'),
        '/employer/vacancies/vac_7/applicants',
      );
    });

    testWidgets('redirects guest away from protected routes to welcome', (
      tester,
    ) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(),
        initialLocation: RouteNames.savedJobs,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Find Your Next Opportunity'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.welcome,
      );
    });

    testWidgets('allows unauthenticated users to access welcome and auth',
        (tester) async {
      for (final location in [RouteNames.welcome, RouteNames.auth]) {
        final router = createAppRouter(
          readSession: () => const AppSessionState(),
          initialLocation: location,
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(router.routeInformationProvider.value.uri.path, location);
        router.dispose();
      }
    });

    testWidgets('allows guests to browse job search', (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(),
        initialLocation: RouteNames.jobSearch,
      );

      await tester.pumpWidget(_routerTestApp(router));
      await tester.pumpAndSettle();

      expect(find.text('Search Jobs'), findsOneWidget);
    });

    testWidgets('allows authenticated job seekers on protected routes',
        (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState.sampleJobSeeker(),
        initialLocation: RouteNames.jobSeekerHome,
      );

      await tester.pumpWidget(_routerTestApp(router));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.jobSeekerHome,
      );
      router.dispose();
    });

    testWidgets('allows authenticated employers on employer routes',
        (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(
          userId: 'emp_001',
          role: UserRole.employer,
          isAuthenticated: true,
        ),
        initialLocation: RouteNames.employerDashboard,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.employerDashboard,
      );
      router.dispose();
    });

    testWidgets('allows guests to view job details', (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(),
        initialLocation: RouteNames.jobDetailsPath('job_001'),
      );

      await tester.pumpWidget(_routerTestApp(router));
      await tester.pumpAndSettle();

      expect(find.text('Job Details'), findsOneWidget);
      expect(find.text('Senior Flutter Developer'), findsOneWidget);
    });

    testWidgets('redirects guest applications to sign in and keeps return path',
        (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(),
        initialLocation: RouteNames.applyJobPath('job_001'),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.auth,
      );
      expect(
        router.routeInformationProvider.value.uri.queryParameters['redirect'],
        RouteNames.applyJobPath('job_001'),
      );
    });

    testWidgets('redirects guest employer messages to sign in and keeps job',
        (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(),
        initialLocation: RouteNames.startConversationPath('job_001'),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['redirect'],
        RouteNames.startConversationPath('job_001'),
      );
    });

    testWidgets('sign in after guest apply returns to the application form',
        (tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          profileProvider.overrideWith((ref) async => null),
          jobRepositoryProvider.overrideWithValue(_FakeJobRepository()),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      router.go(RouteNames.applyJobPath('job_001'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      final createAccount = find.text('New to JobHub? Create Account');
      await tester.ensureVisible(createAccount);
      await tester.tap(createAccount);
      await tester.pumpAndSettle();
      expect(find.text('Join JobHub'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['redirect'],
        RouteNames.applyJobPath('job_001'),
      );

      final switchToSignIn = find.text('Already have an account? Sign In');
      await tester.ensureVisible(switchToSignIn);
      await tester.tap(switchToSignIn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'abebe@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'password123',
      );
      final signInButton = find.byType(FilledButton);
      await tester.ensureVisible(signInButton);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.applyJobPath('job_001'),
      );
      expect(find.text('Choose PDF or DOCX'), findsOneWidget);
    });

    testWidgets('redirects jobSeeker away from employer routes',
        (tester) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState.sampleJobSeeker(),
        initialLocation: RouteNames.employerDashboard,
      );

      await tester.pumpWidget(_routerTestApp(router));
      await tester.pumpAndSettle();

      expect(find.text('Find your next opportunity'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.jobSeekerHome,
      );
    });

    testWidgets('redirects employer away from job-seeker-only routes', (
      tester,
    ) async {
      final router = createAppRouter(
        readSession: () => const AppSessionState(
          userId: 'emp_001',
          role: UserRole.employer,
          isAuthenticated: true,
        ),
        initialLocation: RouteNames.savedJobs,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employer Dashboard'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RouteNames.employerDashboard,
      );
    });
  });
}
