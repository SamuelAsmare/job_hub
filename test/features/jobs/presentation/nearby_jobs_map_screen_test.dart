import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';

import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/domain/repositories/job_repository.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/nearby_jobs_map_screen.dart';

class _FakeNearbyJobRepository implements JobRepository {
  _FakeNearbyJobRepository({this.jobs = const []});

  final List<Job> jobs;
  final searchRequests = <List<double>>[];

  @override
  Future<List<Job>> getJobs() async => const [];

  @override
  Future<Job?> getJobById(String jobId) async => null;

  @override
  Future<List<Job>> searchJobs(String query) async => const [];

  @override
  Future<List<Job>> getJobsByEmployer(String employerId) async => const [];

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async {
    searchRequests.add([latitude, longitude, radiusInKm]);
    return jobs;
  }
}

Position _position() => Position(
      longitude: 38.787,
      latitude: 8.995,
      timestamp: DateTime(2026),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

void main() {
  testWidgets('shows an empty state when no nearby jobs are found',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(
            _FakeNearbyJobRepository(),
          ),
          currentLocationProvider.overrideWith((ref) async => _position()),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ),
    );
    await _acceptLocation(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('No jobs found within'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Search this area'), findsOneWidget);
  });

  testWidgets('shows a loading state without requesting device location',
      (tester) async {
    final location = Completer<Position>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(_FakeNearbyJobRepository()),
          currentLocationProvider.overrideWith((ref) => location.future),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ),
    );
    await _acceptLocation(tester);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    location.complete(_position());
    await tester.pumpAndSettle();
    expect(find.textContaining('No jobs found within'), findsOneWidget);
  });

  testWidgets('shows nearby-job errors', (tester) async {
    final throwingRepository = _ThrowingNearbyJobRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(throwingRepository),
          currentLocationProvider.overrideWith((ref) async => _position()),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ),
    );
    await _acceptLocation(tester);
    await tester.pumpAndSettle();

    expect(
        find.text('Could not load this information. Please try again.'),
      findsOneWidget,
    );
      expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('shows results from the injected repository', (tester) async {
    final job = Job(
      id: 'nearby',
      title: 'Nearby role',
      companyName: 'Local company',
      location: 'Addis Ababa',
      description: 'Role nearby',
      requirements: const [],
      employmentType: 'Full-time',
      postedAt: DateTime(2026),
      employerId: 'employer',
      latitude: 8.996,
      longitude: 38.788,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(
            _FakeNearbyJobRepository(jobs: [job]),
          ),
          currentLocationProvider.overrideWith((ref) async => _position()),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ),
    );
    await _acceptLocation(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('No jobs found within'), findsNothing);
    expect(
      find.text(
        'Found 1 nearby job within 10 km. Tap a red pin to view details.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.location_on), findsOneWidget);
  });

  testWidgets('searches around the map center after panning', (tester) async {
    final repository = _FakeNearbyJobRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(repository),
          currentLocationProvider.overrideWith((ref) async => _position()),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ),
    );
    await _acceptLocation(tester);
    await tester.pumpAndSettle();
    final originalRequest = repository.searchRequests.single;

    await tester.drag(find.byType(FlutterMap), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search this area'));
    await tester.pumpAndSettle();

    expect(repository.searchRequests, hasLength(2));
    expect(
      repository.searchRequests.last[0],
      closeTo(originalRequest[0], 0.00001),
    );
    expect(repository.searchRequests.last[1], isNot(originalRequest[1]));
    expect(repository.searchRequests.last[2], 10);
  });

  testWidgets('supports selecting a search radius up to 1000 km',
      (tester) async {
    final repository = _FakeNearbyJobRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(repository),
          currentLocationProvider.overrideWith((ref) async => _position()),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ),
    );
    await _acceptLocation(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<double>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1000 km').last);
    await tester.pumpAndSettle();

    expect(repository.searchRequests.last[2], 1000);
  });
}

class _ThrowingNearbyJobRepository extends _FakeNearbyJobRepository {
  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) =>
      Future.error(StateError('Nearby request failed'));
}

Future<void> _acceptLocation(WidgetTester tester) async {
  await tester.tap(find.text('Use device location'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pump();
}
