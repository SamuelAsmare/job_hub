import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:job_hub/features/jobs/data/datasources/job_local_datasource.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/domain/repositories/job_repository.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/job_search_screen.dart';

class _FakeJobRepository implements JobRepository {
  final searchQueries = <String>[];

  @override
  Future<List<Job>> getJobs() async => const [];

  @override
  Future<Job?> getJobById(String jobId) async => null;

  @override
  Future<List<Job>> searchJobs(String query) async {
    searchQueries.add(query);
    return const [];
  }

  @override
  Future<List<Job>> getJobsByEmployer(String employerId) async => const [];

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async =>
      const [];
}

class _FailingJobLocalDataSource extends JobLocalDataSource {
  @override
  Future<void> saveRecentSearch(String query) async {
    throw Exception('Persistence unavailable');
  }
}

void main() {
  testWidgets('submitting a search saves it and refreshes recent history',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_hub_recent_searches': ['Backend'],
    });
    final localDataSource = JobLocalDataSource();
    final repository = _FakeJobRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobLocalDataSourceProvider.overrideWithValue(localDataSource),
          jobRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: JobSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Flutter');
    expect(await localDataSource.getRecentSearches(), ['Backend']);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(await localDataSource.getRecentSearches(), ['Flutter', 'Backend']);
    expect(find.widgetWithText(ActionChip, 'Flutter'), findsOneWidget);
  });

  testWidgets('empty searches are not saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final localDataSource = JobLocalDataSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobLocalDataSourceProvider.overrideWithValue(localDataSource),
          jobRepositoryProvider.overrideWithValue(_FakeJobRepository()),
        ],
        child: const MaterialApp(home: JobSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(await localDataSource.getRecentSearches(), isEmpty);
  });

  testWidgets(
      'selecting a recent-search chip executes and updates search history',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_hub_recent_searches': ['Backend', 'Flutter'],
    });
    final localDataSource = JobLocalDataSource();
    final repository = _FakeJobRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobLocalDataSourceProvider.overrideWithValue(localDataSource),
          jobRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: JobSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter'));
    await tester.pumpAndSettle();

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.controller?.text, 'Flutter');
    expect(repository.searchQueries, contains('Flutter'));
    expect(
      await localDataSource.getRecentSearches(),
      ['Flutter', 'Backend'],
    );
    expect(find.text('Recent searches'), findsOneWidget);
  });

  testWidgets('clearing recent searches refreshes the UI', (tester) async {
    SharedPreferences.setMockInitialValues({
      'job_hub_recent_searches': ['Backend', 'Flutter'],
    });
    final localDataSource = JobLocalDataSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobLocalDataSourceProvider.overrideWithValue(localDataSource),
          jobRepositoryProvider.overrideWithValue(_FakeJobRepository()),
        ],
        child: const MaterialApp(home: JobSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent searches'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Clear'));
    await tester.pumpAndSettle();

    expect(await localDataSource.getRecentSearches(), isEmpty);
    expect(find.text('Recent searches'), findsNothing);
  });

  testWidgets('persistence errors do not crash the search screen',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobLocalDataSourceProvider
              .overrideWithValue(_FailingJobLocalDataSource()),
          jobRepositoryProvider.overrideWithValue(_FakeJobRepository()),
        ],
        child: const MaterialApp(home: JobSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Flutter');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.byType(JobSearchScreen), findsOneWidget);
  });
}
