import '../../domain/models/job_seeker_profile.dart';
import '../../domain/repositories/job_seeker_profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class JobSeekerProfileRepositoryImpl implements JobSeekerProfileRepository {
  JobSeekerProfileRepositoryImpl(this._remoteDataSource);

  final ProfileRemoteDataSource _remoteDataSource;

  @override
  Future<JobSeekerProfile?> getProfile(String userId) {
    return _remoteDataSource.getProfile();
  }

  @override
  Future<void> updateProfile(JobSeekerProfile profile) {
    return _remoteDataSource.updateProfile(profile);
  }
}
