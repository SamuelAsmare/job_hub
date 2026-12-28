import 'package:geolocator/geolocator.dart';

enum LocationFailureKind { denied, deniedForever, serviceDisabled, unavailable }

class LocationFailure implements Exception {
  const LocationFailure(this.kind);
  final LocationFailureKind kind;

  @override
  String toString() => switch (kind) {
        LocationFailureKind.denied => 'Location permission was denied.',
        LocationFailureKind.deniedForever => 'Location permission is blocked.',
        LocationFailureKind.serviceDisabled =>
          'Location services are disabled.',
        LocationFailureKind.unavailable => 'Your location is unavailable.',
      };
}

/// Wraps device APIs so permission outcomes can be tested without GPS.
class LocationPlatform {
  Future<bool> servicesEnabled() => Geolocator.isLocationServiceEnabled();
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();
  Future<Position> position() => Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(timeLimit: Duration(seconds: 20)),
      );
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

class LocationService {
  LocationService({LocationPlatform? platform})
      : platform = platform ?? LocationPlatform();

  final LocationPlatform platform;

  Future<Position> getCurrentLocation() async {
    if (!await platform.servicesEnabled()) {
      throw const LocationFailure(LocationFailureKind.serviceDisabled);
    }
    var permission = await platform.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await platform.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(LocationFailureKind.deniedForever);
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const LocationFailure(LocationFailureKind.denied);
    }
    try {
      return await platform.position();
    } catch (_) {
      throw const LocationFailure(LocationFailureKind.unavailable);
    }
  }
}
