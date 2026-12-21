
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:job_hub/features/jobs/data/datasources/job_local_datasource.dart';
import 'package:job_hub/features/jobs/data/datasources/job_remote_datasource.dart';
import 'package:job_hub/features/jobs/data/repositories/job_repository_impl.dart';
import 'package:job_hub/features/jobs/data/sample_data/sample_jobs.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';

class FakeJobRemoteDataSource implements JobRemoteDataSource {
  List<Job> jobs = sampleJobs;
  Job? singleJob;
  bool shouldFail = false;

  @override
  Future<List<Job>> getJobs() async {
    if (shouldFail) throw Exception('API unavailable');
    return jobs;
  }

  @override
  Future<Job?> getJobById(String jobId) async {
    if (shouldFail) throw Exception('API unavailable');
    return singleJob ?? jobs.where((job) => job.id == jobId).firstOrNull;
  }

  @override
  Future<List<Job>> searchJobs(String query) async {
    if (shouldFail) throw Exception('API unavailable');

    final normalized = query.toLowerCase();
    return jobs
        .where((job) =>
            job.title.toLowerCase().contains(normalized) ||
            job.companyName.toLowerCase().contains(normalized))
        .toList();
  }

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async {
    if (shouldFail) throw Exception('API unavailable');

    return jobs.where((job) {
      return job.latitude != null && job.longitude != null;
    }).toList();
  }

  @override
  void close() {}
}

void main() {
  late JobLocalDataSource localDataSource;
  late FakeJobRemoteDataSource remoteDataSource;
  late JobRepositoryImpl repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});

    localDataSource = JobLocalDataSource();
    remoteDataSource = FakeJobRemoteDataSource();

    repository = JobRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
    );
  });

  group('JobRepositoryImpl', () {
    test('fetches jobs from remote data source', () async {
      final jobs = await repository.getJobs();

      expect(jobs.length, 3);
      expect(jobs.first.id, 'job_001');
    });

    test('saves remotely fetched jobs to local cache', () async {
      await repository.getJobs();

      final cachedJobs = await localDataSource.getJobs();

      expect(cachedJobs.length, 3);
      expect(cachedJobs.first.id, 'job_001');
    });

    test('uses local cache when remote request fails', () async {
      await localDataSource.saveJobs([sampleJobs.first]);
      remoteDataSource.shouldFail = true;

      final jobs = await repository.getJobs();

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_001');
    });

    test('fetches a job by ID from remote data source', () async {
      final job = await repository.getJobById('job_001');

      expect(job, isNotNull);
      expect(job!.title, 'Senior Flutter Developer');
    });

    test('uses local cache when fetching a job fails', () async {
      await localDataSource.saveJobs([sampleJobs.first]);
      remoteDataSource.shouldFail = true;

      final job = await repository.getJobById('job_001');

      expect(job, isNotNull);
      expect(job!.id, 'job_001');
    });

    test('searches jobs and stores the recent search', () async {
      final jobs = await repository.searchJobs('Flutter');

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_001');

      final searches = await localDataSource.getRecentSearches();
      expect(searches, ['Flutter']);
    });

    test('search results do not overwrite the full jobs cache', () async {
      await localDataSource.saveJobs(sampleJobs);

      remoteDataSource.jobs = [sampleJobs.first];

      await repository.searchJobs('Flutter');

      final cachedJobs = await localDataSource.getJobs();

      expect(cachedJobs.length, 3);
    });

    test('filters jobs by employer ID', () async {
      final jobs = await repository.getJobsByEmployer('emp_001');

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_001');
    });

    test('uses local data when nearby request fails', () async {
      await localDataSource.saveJobs(sampleJobs);
      remoteDataSource.shouldFail = true;

      final jobs = await repository.getNearbyJobs(
        latitude: 8.995,
        longitude: 38.787,
        radiusInKm: 10,
      );

      expect(jobs, isNotEmpty);
      expect(jobs.every((job) => job.latitude != null), isTrue);
      expect(jobs.every((job) => job.location != 'Remote'), isTrue);
    });

    test('nearby results do not overwrite the full jobs cache', () async {
      await localDataSource.saveJobs(sampleJobs);

      await repository.getNearbyJobs(
        latitude: 8.995,
        longitude: 38.787,
        radiusInKm: 10,
      );

      final cachedJobs = await localDataSource.getJobs();

      expect(cachedJobs.length, 3);
    });
  });
}
