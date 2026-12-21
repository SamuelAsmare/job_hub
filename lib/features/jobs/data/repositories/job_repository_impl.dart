
import '../../domain/models/job.dart';
import '../../domain/repositories/job_repository.dart';
import '../../domain/utils/distance_calculator.dart';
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
    try {
      final jobs = await _remoteDataSource.getJobs();
      await _localDataSource.saveJobs(jobs);
      return jobs;
    } catch (_) {
      return _localDataSource.getJobs();
    }
  }

  @override
  Future<Job?> getJobById(String jobId) async {
    try {
      final job = await _remoteDataSource.getJobById(jobId);

      if (job != null) return job;
      return await _localDataSource.getJobById(jobId);
    } catch (_) {
      return await _localDataSource.getJobById(jobId);
    }
  }

  @override
  Future<List<Job>> searchJobs(String query) async {
    await _localDataSource.saveRecentSearch(query);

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
    try {
      final jobs = await _remoteDataSource.getNearbyJobs(
        latitude: latitude,
        longitude: longitude,
        radiusInKm: radiusInKm,
      );
      return jobs;
    } catch (_) {
      final jobs = await _localDataSource.getJobs();

      final nearbyJobs = jobs.where((job) {
        if (job.location.toLowerCase().contains('remote')) {
          return false;
        }

        if (job.latitude == null || job.longitude == null) {
          return false;
        }

        final distance = DistanceCalculator.calculateDistance(
          startLatitude: latitude,
          startLongitude: longitude,
          endLatitude: job.latitude!,
          endLongitude: job.longitude!,
        );

        return distance <= radiusInKm;
      }).toList();

      nearbyJobs.sort((a, b) {
        final distanceA = DistanceCalculator.calculateDistance(
          startLatitude: latitude,
          startLongitude: longitude,
          endLatitude: a.latitude!,
          endLongitude: a.longitude!,
        );

        final distanceB = DistanceCalculator.calculateDistance(
          startLatitude: latitude,
          startLongitude: longitude,
          endLatitude: b.latitude!,
          endLongitude: b.longitude!,
        );

        return distanceA.compareTo(distanceB);
      });

      return nearbyJobs;
    }
  }
}
