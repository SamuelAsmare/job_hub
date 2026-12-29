import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/jobs/data/datasources/job_local_datasource.dart';
import 'package:job_hub/features/jobs/data/datasources/job_remote_datasource.dart';
import 'package:job_hub/features/jobs/data/repositories/job_repository_impl.dart';
import 'package:job_hub/features/jobs/data/sample_data/sample_jobs.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late JobLocalDataSource dataSource;
  late JobRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dataSource = JobLocalDataSource();
    await dataSource.saveJobs(sampleJobs);
    repository = JobRepositoryImpl(
      localDataSource: dataSource,
      remoteDataSource: _UnavailableJobRemoteDataSource(),
    );
  });

  group('JobRepository', () {
    test('should return all available jobs', () async {
      final jobs = await repository.getJobs();

      expect(jobs.length, 3);
    });

    test('should find a job by its ID', () async {
      final job = await repository.getJobById('job_001');

      expect(job, isNotNull);
      expect(job!.title, 'Senior Flutter Developer');
    });

    test('should return null for an unknown job ID', () async {
      final job = await repository.getJobById('unknown_job');

      expect(job, isNull);
    });

    test('should search jobs by title', () async {
      final jobs = await repository.searchJobs('Flutter');

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_001');
    });

    test('should search jobs by company name', () async {
      final jobs = await repository.searchJobs('Creative Hive');

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_002');
    });

    test('should search jobs by location', () async {
      final jobs = await repository.searchJobs('Remote');

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_002');
    });

    test('should return all jobs for an empty search query', () async {
      final jobs = await repository.searchJobs('');

      expect(jobs.length, 3);
    });

    test('should filter jobs by employer ID', () async {
      final jobs = await repository.getJobsByEmployer('emp_001');

      expect(jobs.length, 1);
      expect(jobs.first.id, 'job_001');
    });
  });
}

class _UnavailableJobRemoteDataSource implements JobRemoteDataSource {
  @override
  Future<List<Job>> getJobsByLocation(String location) async {
    throw StateError('Remote jobs API unavailable in repository unit tests.');
  }

  @override
  Future<List<Job>> getJobs() async {
    throw StateError('Remote jobs API unavailable in repository unit tests.');
  }

  @override
  Future<Job?> getJobById(String jobId) async {
    throw StateError('Remote jobs API unavailable in repository unit tests.');
  }

  @override
  Future<List<Job>> searchJobs(String query) async {
    throw StateError('Remote jobs API unavailable in repository unit tests.');
  }

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async {
    throw StateError('Remote jobs API unavailable in repository unit tests.');
  }

  @override
  void close() {}
}
