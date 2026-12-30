import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/profile_remote_data_source.dart';
import '../../data/datasources/cv_storage_data_source.dart';
import '../../data/repositories/job_seeker_profile_repository_impl.dart';
import '../../domain/models/job_seeker_profile.dart';
import '../../domain/repositories/job_seeker_profile_repository.dart';
import '../../../../core/providers/api_client_provider.dart';

final profileRemoteDataSourceProvider =
    Provider<ProfileRemoteDataSource>((ref) {
  return ProfileRemoteDataSource(
    ref.watch(apiClientProvider),
  );
});

final cvStorageDataSourceProvider = Provider<CvStorageDataSource>((ref) {
  return CvStorageDataSource(apiClient: ref.watch(apiClientProvider));
});

final jobSeekerProfileRepositoryProvider =
    Provider<JobSeekerProfileRepository>((ref) {
  return JobSeekerProfileRepositoryImpl(
    ref.watch(profileRemoteDataSourceProvider),
  );
});

final profileProvider = FutureProvider<JobSeekerProfile?>((ref) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) {
    return null;
  }

  return ref.watch(jobSeekerProfileRepositoryProvider).getProfile(user.id);
});

final updateProfileProvider =
    Provider<Future<void> Function(JobSeekerProfile)>((ref) {
  return (profile) async {
    await ref.read(jobSeekerProfileRepositoryProvider).updateProfile(profile);
    ref.invalidate(profileProvider);
  };
});
