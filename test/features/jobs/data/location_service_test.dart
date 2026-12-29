import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:job_hub/features/jobs/data/services/location_service.dart';

class FakeLocationPlatform extends LocationPlatform {
  bool enabled = true;
  LocationPermission current = LocationPermission.denied;
  LocationPermission requested = LocationPermission.denied;
  int requests = 0;
  int positions = 0;
  bool failPosition = false;

  @override
  Future<bool> servicesEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => current;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return requested;
  }

  @override
  Future<Position> position() async {
    positions++;
    if (failPosition) throw StateError('GPS unavailable');
    return Position(
      latitude: 9,
      longitude: 38,
      timestamp: DateTime(2026),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  Matcher failure(LocationFailureKind kind) => throwsA(
        isA<LocationFailure>().having((e) => e.kind, 'kind', kind),
      );

  test('requests permission and obtains a position when granted', () async {
    final platform = FakeLocationPlatform()
      ..requested = LocationPermission.whileInUse;
    final position =
        await LocationService(platform: platform).getCurrentLocation();
    expect(position.latitude, 9);
    expect(platform.requests, 1);
    expect(platform.positions, 1);
  });

  test('denial does not access GPS', () async {
    final platform = FakeLocationPlatform();
    await expectLater(LocationService(platform: platform).getCurrentLocation(),
        failure(LocationFailureKind.denied));
    expect(platform.positions, 0);
  });

  test('permanent denial does not request permission again', () async {
    final platform = FakeLocationPlatform()
      ..current = LocationPermission.deniedForever;
    await expectLater(LocationService(platform: platform).getCurrentLocation(),
        failure(LocationFailureKind.deniedForever));
    expect(platform.requests, 0);
    expect(platform.positions, 0);
  });

  test('disabled services do not request permission', () async {
    final platform = FakeLocationPlatform()..enabled = false;
    await expectLater(LocationService(platform: platform).getCurrentLocation(),
        failure(LocationFailureKind.serviceDisabled));
    expect(platform.requests, 0);
    expect(platform.positions, 0);
  });

  test('position failure is reported as unavailable', () async {
    final platform = FakeLocationPlatform()
      ..current = LocationPermission.always
      ..failPosition = true;
    await expectLater(LocationService(platform: platform).getCurrentLocation(),
        failure(LocationFailureKind.unavailable));
  });
}
