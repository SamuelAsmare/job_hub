import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/data/datasources/job_local_datasource.dart';
import 'package:job_hub/features/jobs/data/sample_data/sample_jobs.dart';

void main() {
  late JobLocalDataSource dataSource;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dataSource = JobLocalDataSource();
  });

  group('JobLocalDataSource', () {
    test('returns an empty list when no cache exists', () async {
      final jobs = await dataSource.getJobs();

      expect(jobs, isEmpty);
    });

    test('returns an empty list when cached JSON is malformed', () async {
      SharedPreferences.setMockInitialValues({
        'job_hub_jobs_cache': '{"malformed":',
      });
      dataSource = JobLocalDataSource();

      expect(await dataSource.getJobs(), isEmpty);
    });

    test('saves jobs to persistent cache', () async {
      await dataSource.saveJobs([sampleJobs.first]);

      final jobs = await dataSource.getJobs();

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_001');
      expect(jobs.first.title, 'Senior Flutter Developer');
    });

    test('preserves job fields when loading cached jobs', () async {
      await dataSource.saveJobs([sampleJobs.first]);

      final restoredDataSource = JobLocalDataSource();
      final jobs = await restoredDataSource.getJobs();
      final job = jobs.first;

      expect(job.companyName, sampleJobs.first.companyName);
      expect(job.requirements, sampleJobs.first.requirements);
      expect(job.postedAt, sampleJobs.first.postedAt);
      expect(job.latitude, sampleJobs.first.latitude);
      expect(job.longitude, sampleJobs.first.longitude);
    });

    test('returns an empty list when an empty cache exists', () async {
      await dataSource.saveJobs([]);

      final jobs = await dataSource.getJobs();

      expect(jobs, isEmpty);
    });

    test('stores recent searches', () async {
      await dataSource.saveRecentSearch('Flutter');

      final searches = await dataSource.getRecentSearches();

      expect(searches, ['Flutter']);
    });

    test('does not store duplicate recent searches', () async {
      await dataSource.saveRecentSearch('Flutter');
      await dataSource.saveRecentSearch('Backend');
      await dataSource.saveRecentSearch('flutter');

      final searches = await dataSource.getRecentSearches();

      expect(searches, ['flutter', 'Backend']);
    });

    test('keeps only the ten most recent searches', () async {
      for (var i = 1; i <= 12; i++) {
        await dataSource.saveRecentSearch('Search $i');
      }

      final searches = await dataSource.getRecentSearches();

      expect(searches.length, 10);
      expect(searches.first, 'Search 12');
      expect(searches.last, 'Search 3');
    });

    test('ignores empty recent searches', () async {
      await dataSource.saveRecentSearch('   ');

      final searches = await dataSource.getRecentSearches();

      expect(searches, isEmpty);
    });

    test('clears recent searches', () async {
      await dataSource.saveRecentSearch('Flutter');
      await dataSource.saveRecentSearch('Backend');

      await dataSource.clearRecentSearches();

      expect(await dataSource.getRecentSearches(), isEmpty);
    });

    test('recent searches provider restores persisted searches', () async {
      await dataSource.saveRecentSearch('Flutter');
      await dataSource.saveRecentSearch('Backend');

      final container = ProviderContainer(
        overrides: [
          jobLocalDataSourceProvider.overrideWithValue(dataSource),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(recentSearchesProvider.future),
        ['Backend', 'Flutter'],
      );
    });
  });
}
