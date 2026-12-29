import '../../domain/models/job.dart';
import '../../domain/repositories/job_repository.dart';
import '../datasources/job_local_datasource.dart';
import '../datasources/job_remote_datasource.dart';

class JobRepositoryImpl implements JobRepository {
  JobRepositoryImpl({
    required JobLocalDataSource localDataSource,
    required JobRemoteDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final JobLocalDataSource _localDataSource;
  final JobRemoteDataSource _remoteDataSource;

  @override
  Future<List<Job>> getJobs() async {
    final List<Job> jobs;
    try {
      jobs = await _remoteDataSource.getJobs();
    } catch (_) {
      return _localDataSource.getJobs();
    }
    try {
      await _localDataSource.saveJobs(jobs);
    } catch (_) {
      // A cache write failure must not hide fresh server results.
    }
    return jobs;
  }

  @override
  Future<Job?> getJobById(String jobId) async {
    try {
      return await _remoteDataSource.getJobById(jobId);
    } catch (_) {
      return await _localDataSource.getJobById(jobId);
    }
  }

  @override
  Future<List<Job>> searchJobs(String query) async {
    try {
      final jobs = await _remoteDataSource.searchJobs(query);
      return jobs;
    } catch (_) {
      return _localDataSource.searchJobs(query);
    }
  }

  @override
  Future<List<Job>> getJobsByEmployer(String employerId) async {
    await getJobs();
    return _localDataSource.getJobsByEmployer(employerId);
  }

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async {
    return _remoteDataSource.getNearbyJobs(
      latitude: latitude,
      longitude: longitude,
      radiusInKm: radiusInKm,
    );
  }
}
