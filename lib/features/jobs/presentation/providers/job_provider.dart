import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/job_local_datasource.dart';
import '../../data/datasources/job_remote_datasource.dart';
import '../../data/repositories/job_repository_impl.dart';
import '../../data/services/location_service.dart';
import '../../domain/models/job.dart';
import '../../domain/repositories/job_repository.dart';

// Provides the API client for public REST requests.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.close);
  return client;
});

// Provides the location service.
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Provides the user's current device location.
final currentLocationProvider = FutureProvider<Position>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  return locationService.getCurrentLocation();
}, retry: (count, error) => null);

// Provides the local data source.
final jobLocalDataSourceProvider = Provider<JobLocalDataSource>((ref) {
  return JobLocalDataSource();
});

// Provides the remote data source.
final jobRemoteDataSourceProvider = Provider<JobRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return JobRemoteDataSource(apiClient);
});

// Provides the job repository.
final jobRepositoryProvider = Provider<JobRepository>((ref) {
  final localDataSource = ref.watch(jobLocalDataSourceProvider);
  final remoteDataSource = ref.watch(jobRemoteDataSourceProvider);

  return JobRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
  );
});

// Provides all available jobs.
final jobsProvider = FutureProvider<List<Job>>((ref) {
  final repository = ref.watch(jobRepositoryProvider);
  return repository.getJobs();
});

// Manages persisted recent search terms for the job search screen.
class RecentSearchesNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    final localDataSource = ref.watch(jobLocalDataSourceProvider);
    try {
      return await localDataSource.getRecentSearches();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveSearch(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) return;

    final localDataSource = ref.read(jobLocalDataSourceProvider);
    try {
      await localDataSource.saveRecentSearch(normalizedQuery);
      state = AsyncData(await localDataSource.getRecentSearches());
    } catch (_) {
      // Persistence must not prevent or crash job search.
    }
  }

  Future<void> clear() async {
    final localDataSource = ref.read(jobLocalDataSourceProvider);
    try {
      await localDataSource.clearRecentSearches();
      state = const AsyncData([]);
    } catch (_) {
      // Keep the current UI state when clearing cannot be persisted.
    }
  }
}

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesNotifier, List<String>>(
  RecentSearchesNotifier.new,
);

// Provides a single job by its ID.
final jobByIdProvider = FutureProvider.family<Job?, String>((ref, jobId) {
  final repository = ref.watch(jobRepositoryProvider);
  return repository.getJobById(jobId);
});

// Provides search results based on the search query.
final jobSearchProvider =
    FutureProvider.family<List<Job>, String>((ref, query) {
  final repository = ref.watch(jobRepositoryProvider);
  return repository.searchJobs(query);
});

final cityJobsProvider = FutureProvider.family<List<Job>, String>((ref, city) {
  return ref.watch(jobRemoteDataSourceProvider).getJobsByLocation(city);
}, retry: (count, error) => null);

/// Manages the active search query string.
class JobSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value.trim();

  void clear() => state = '';
}

final jobSearchQueryProvider = NotifierProvider<JobSearchQueryNotifier, String>(
  JobSearchQueryNotifier.new,
);

// Provides jobs posted by a specific employer.
final jobsByEmployerProvider =
    FutureProvider.family<List<Job>, String>((ref, employerId) {
  final repository = ref.watch(jobRepositoryProvider);
  return repository.getJobsByEmployer(employerId);
});

/// Provides nearby jobs around the selected map center.
final nearbyJobsProvider =
    FutureProvider.family<List<Job>, NearbyJobsParams>((ref, params) async {
  final repository = ref.watch(jobRepositoryProvider);

  return repository.getNearbyJobs(
    latitude: params.latitude,
    longitude: params.longitude,
    radiusInKm: params.radiusInKm,
  );
}, retry: (count, error) => null);

/// Holds the parameters required to search for nearby jobs.
class NearbyJobsParams {
  final double latitude;
  final double longitude;
  final double radiusInKm;

  const NearbyJobsParams({
    required this.latitude,
    required this.longitude,
    required this.radiusInKm,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NearbyJobsParams &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          radiusInKm == other.radiusInKm;

  @override
  int get hashCode => Object.hash(latitude, longitude, radiusInKm);
}
