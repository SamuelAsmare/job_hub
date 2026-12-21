import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart' as app_providers;
import '../../data/repositories/saved_job_repository_impl.dart';
import '../../domain/models/saved_job.dart';
import '../../domain/repositories/saved_job_repository.dart';

/// Provider for the [SavedJobRepository] implementation.
final savedJobRepositoryProvider = Provider<SavedJobRepository>((ref) {
  return SavedJobRepositoryImpl();
});

/// Riverpod AsyncNotifier managing the state of saved jobs for the active user.
class SavedJobsNotifier extends AsyncNotifier<List<SavedJob>> {
  @override
  Future<List<SavedJob>> build() async {
    final userId = ref.watch(app_providers.currentUserIdProvider);
    if (userId == null || userId.trim().isEmpty) return const [];

    final repository = ref.watch(savedJobRepositoryProvider);
    return repository.getSavedJobs(userId);
  }

  /// Saves a job and refreshes state.
  Future<void> saveJob(SavedJob savedJob) async {
    final userId = ref.read(app_providers.currentUserIdProvider);
    if (userId == null || userId.trim().isEmpty) return;

    final repository = ref.read(savedJobRepositoryProvider);
    await repository.saveJob(savedJob.copyWith(userId: userId));
    ref.invalidateSelf();
    await future;
  }

  /// Removes a saved job matching [jobId] for the current user and updates state.
  Future<void> removeSavedJob(String jobId) async {
    final userId = ref.read(app_providers.currentUserIdProvider);
    if (userId == null || userId.trim().isEmpty) return;

    final repository = ref.read(savedJobRepositoryProvider);
    await repository.removeSavedJob(userId, jobId);
    ref.invalidateSelf();
    await future;
  }

  /// Checks whether a job is currently saved for the active user.
  bool isJobSaved(String jobId) {
    final currentList = state.value;
    if (currentList == null) return false;
    return currentList.any((item) => item.jobId == jobId);
  }

  /// Manually reloads saved jobs from the repository.
  Future<void> refresh() async {
    final userId = ref.read(app_providers.currentUserIdProvider);
    if (userId == null || userId.trim().isEmpty) {
      state = const AsyncData([]);
      return;
    }

    ref.invalidateSelf();
    await future;
  }
}

/// The main provider exposing the list of saved jobs to the UI.
final savedJobsProvider =
    AsyncNotifierProvider<SavedJobsNotifier, List<SavedJob>>(
  SavedJobsNotifier.new,
);
