import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app_providers;
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/saved_jobs/domain/models/saved_job.dart';
import 'package:job_hub/features/saved_jobs/domain/repositories/saved_job_repository.dart';
import 'package:job_hub/features/saved_jobs/presentation/providers/saved_job_provider.dart';
import 'package:job_hub/features/saved_jobs/presentation/screens/saved_jobs_screen.dart';
import 'package:job_hub/features/saved_jobs/presentation/widgets/saved_job_card.dart';
import 'package:job_hub/core/theme/app_theme.dart';

class InMemorySavedJobRepository implements SavedJobRepository {
  InMemorySavedJobRepository({List<SavedJob> initialJobs = const []})
      : _savedJobs = List.of(initialJobs);

  final List<SavedJob> _savedJobs;

  @override
  Future<List<SavedJob>> getSavedJobs(String userId) async =>
      _savedJobs.where((savedJob) => savedJob.userId == userId).toList()
        ..sort((a, b) => b.savedAt.compareTo(a.savedAt));

  @override
  Future<void> saveJob(SavedJob savedJob) async {
    if (!_savedJobs.any(
      (item) => item.userId == savedJob.userId && item.jobId == savedJob.jobId,
    )) {
      _savedJobs.add(savedJob);
    }
  }

  @override
  Future<void> removeSavedJob(String userId, String jobId) async {
    _savedJobs.removeWhere(
      (savedJob) => savedJob.userId == userId && savedJob.jobId == jobId,
    );
  }

  @override
  Future<bool> isJobSaved(String userId, String jobId) async => _savedJobs.any(
        (savedJob) => savedJob.userId == userId && savedJob.jobId == jobId,
      );
}

void main() {
  Widget buildTestableWidget({
    List<SavedJob>? initialJobs,
    SavedJobRepository? repository,
  }) {
    final repo = repository ??
        InMemorySavedJobRepository(initialJobs: initialJobs ?? []);

    return ProviderScope(
      overrides: [
        savedJobRepositoryProvider.overrideWithValue(repo),
        app_providers.currentUserIdProvider.overrideWithValue('user_001'),
      ],
      child: const MaterialApp(
        home: SavedJobsScreen(),
      ),
    );
  }

  group('SavedJobsScreen', () {
    testWidgets(
        'The screen displays the empty state when there are no saved jobs',
        (tester) async {
      await tester.pumpWidget(buildTestableWidget(initialJobs: []));
      await tester.pumpAndSettle();

      expect(find.text('No Saved Jobs Yet'), findsOneWidget);
      expect(find.byType(SavedJobCard), findsNothing);
    });

    testWidgets('saved jobs empty state uses dark theme colors',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            savedJobRepositoryProvider.overrideWithValue(
              InMemorySavedJobRepository(),
            ),
            app_providers.currentUserIdProvider.overrideWithValue('user_001'),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const SavedJobsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final title = tester.widget<Text>(find.text('Saved Jobs'));
      expect(title.style?.color, AppTheme.darkTheme.colorScheme.onSurface);
    });

    testWidgets('The screen displays saved jobs', (tester) async {
      final sampleList = [
        SavedJob(
          id: 'saved_001',
          userId: 'user_001',
          jobId: 'job_001',
          savedAt: DateTime(2026, 11, 20),
        ),
        SavedJob(
          id: 'saved_002',
          userId: 'user_001',
          jobId: 'job_002',
          savedAt: DateTime(2026, 11, 22),
        ),
      ];

      await tester.pumpWidget(buildTestableWidget(initialJobs: sampleList));
      await tester.pumpAndSettle();

      expect(find.byType(SavedJobCard), findsNWidgets(2));
      expect(find.text('Job Reference #job_001'), findsOneWidget);
      expect(find.text('Job Reference #job_002'), findsOneWidget);
    });

    testWidgets('Removing a saved job updates the UI', (tester) async {
      final sampleList = [
        SavedJob(
          id: 'saved_001',
          userId: 'user_001',
          jobId: 'job_001',
          savedAt: DateTime(2026, 11, 20),
        ),
      ];

      await tester.pumpWidget(buildTestableWidget(initialJobs: sampleList));
      await tester.pumpAndSettle();

      expect(find.byType(SavedJobCard), findsOneWidget);
      expect(find.text('Job Reference #job_001'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove from saved jobs'));
      await tester.pumpAndSettle();

      expect(find.byType(SavedJobCard), findsNothing);
      expect(find.text('No Saved Jobs Yet'), findsOneWidget);
      expect(find.text('Job removed from saved list'), findsOneWidget);
    });

    testWidgets('Loading state renders CircularProgressIndicator initially',
        (tester) async {
      final notifier = CompleterNotifier();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            savedJobsProvider.overrideWith(() => notifier),
          ],
          child: const MaterialApp(
            home: SavedJobsScreen(),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      notifier.completer.complete([]);
      await tester.pumpAndSettle();
    });

    testWidgets('Error state renders error UI and retry button',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            savedJobsProvider.overrideWith(ErrorNotifier.new),
          ],
          child: const MaterialApp(
            home: SavedJobsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Unable to load saved jobs'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });

    testWidgets(
        'renders loaded job details and navigates to job details on tap',
        (tester) async {
      final savedJob = SavedJob(
        id: 'saved_001',
        userId: 'user_001',
        jobId: 'job_001',
        savedAt: DateTime(2026, 11, 20),
      );
      final job = Job(
        id: 'job_001',
        title: 'Senior Flutter Engineer',
        companyName: 'EthioTech',
        location: 'Addis Ababa',
        description: 'Build mobile apps',
        requirements: const ['Flutter'],
        employmentType: 'Full-time',
        salary: '45,000 ETB',
        postedAt: DateTime(2026, 11, 18),
        employerId: 'emp_001',
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const SavedJobsScreen(),
          ),
          GoRoute(
            path: '/jobs/:jobId',
            builder: (context, state) => Scaffold(
              body: Text('Details for ${state.pathParameters['jobId']}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            savedJobRepositoryProvider.overrideWithValue(
              InMemorySavedJobRepository(initialJobs: [savedJob]),
            ),
            app_providers.currentUserIdProvider.overrideWithValue('user_001'),
            jobByIdProvider('job_001').overrideWith((ref) async => job),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Senior Flutter Engineer'), findsOneWidget);
      expect(find.text('EthioTech'), findsOneWidget);
      expect(find.text('Addis Ababa'), findsOneWidget);
      expect(find.text('Full-time'), findsOneWidget);
      expect(find.text('45,000 ETB'), findsOneWidget);
      expect(find.text('View details'), findsOneWidget);

      await tester.tap(find.byType(SavedJobCard));
      await tester.pumpAndSettle();

      expect(find.text('Details for job_001'), findsOneWidget);
    });
  });
}

class CompleterNotifier extends SavedJobsNotifier {
  final completer = Completer<List<SavedJob>>();

  @override
  Future<List<SavedJob>> build() => completer.future;
}

class ErrorNotifier extends SavedJobsNotifier {
  @override
  Future<List<SavedJob>> build() {
    throw Exception('Failed to fetch saved jobs');
  }
}
