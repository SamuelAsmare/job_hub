import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/features/jobs/data/services/location_service.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/nearby_jobs_map_screen.dart';

class _SettingsPlatform extends LocationPlatform {
  int appSettings = 0;
  int locationSettings = 0;
  @override
  Future<bool> openAppSettings() async {
    appSettings++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettings++;
    return true;
  }
}

class _GrantedPlatform extends LocationPlatform {
  @override
  Future<bool> servicesEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets('city search validates input and shows matching jobs without GPS',
      (tester) async {
    final job = Job(
      id: 'job-1',
      title: 'Software Engineer',
      companyName: 'Example',
      location: 'Addis Ababa',
      description: 'Build applications',
      requirements: const [],
      employmentType: 'Full-time',
      postedAt: DateTime(2026),
      employerId: 'employer-1',
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        cityJobsProvider('addis ababa').overrideWith((ref) async => [job]),
      ],
      child: const MaterialApp(home: NearbyJobsMapScreen()),
    ));
    await tester.tap(find.text('Search by city'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'A');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Enter at least two characters.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Addis Ababa');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Software Engineer'), findsOneWidget);
  });

  testWidgets('city search offers retry when offline', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        cityJobsProvider('addis').overrideWith((ref) async {
          throw const ApiException(
            type: ApiErrorType.network,
            message: 'Offline',
          );
        }),
      ],
      child: const MaterialApp(home: NearbyJobsMapScreen()),
    ));
    await tester.tap(find.text('Search by city'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Addis');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to connect. Check your connection and try again.'),
        findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  for (final kind in LocationFailureKind.values) {
    testWidgets('handles ${kind.name} after consent', (tester) async {
      var calls = 0;
      final platform = _SettingsPlatform();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          locationServiceProvider
              .overrideWithValue(LocationService(platform: platform)),
          currentLocationProvider.overrideWith((ref) async {
            calls++;
            throw LocationFailure(kind);
          }),
        ],
        child: const MaterialApp(home: NearbyJobsMapScreen()),
      ));
      expect(calls, 0);
      await tester.tap(find.text('Use device location'));
      await tester.pumpAndSettle();
      expect(find.text('Allow location for nearby jobs?'), findsOneWidget);
      expect(calls, 0);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Unable to get your location'), findsOneWidget);
      if (kind == LocationFailureKind.deniedForever) {
        await tester.tap(find.text('Open app settings'));
        await tester.pump();
        expect(platform.appSettings, 1);
      } else if (kind == LocationFailureKind.serviceDisabled) {
        await tester.tap(find.text('Open location settings'));
        await tester.pump();
        expect(platform.locationSettings, 1);
      }
      await tester.tap(find.text('Search by city'));
      await tester.pumpAndSettle();
      expect(find.text('City or location'), findsOneWidget);
    });
  }

  testWidgets('refusing rationale never requests location', (tester) async {
    var calls = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentLocationProvider.overrideWith((ref) async {
          calls++;
          throw const LocationFailure(LocationFailureKind.denied);
        }),
      ],
      child: const MaterialApp(home: NearbyJobsMapScreen()),
    ));
    await tester.tap(find.text('Use device location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search by city').last);
    await tester.pumpAndSettle();
    expect(find.text('City or location'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('loads location directly when OS permission is already granted',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        locationServiceProvider.overrideWithValue(
          LocationService(platform: _GrantedPlatform()),
        ),
        currentLocationProvider.overrideWith((ref) async {
          calls++;
          throw const LocationFailure(LocationFailureKind.unavailable);
        }),
      ],
      child: const MaterialApp(home: NearbyJobsMapScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Find jobs near you'), findsNothing);
    expect(find.text('Allow location for nearby jobs?'), findsNothing);
    expect(calls, 1);
  });

  testWidgets('persists location consent across screen rebuilds',
      (tester) async {
    SharedPreferences.setMockInitialValues({'job_hub_location_consent': true});
    var calls = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentLocationProvider.overrideWith((ref) async {
          calls++;
          throw const LocationFailure(LocationFailureKind.denied);
        }),
      ],
      child: const MaterialApp(home: NearbyJobsMapScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Find jobs near you'), findsNothing);
    expect(find.text('Allow location for nearby jobs?'), findsNothing);
    expect(calls, 1);
  });
}
