import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/widgets/data_load_error.dart';
import '../providers/job_provider.dart';
import '../../domain/models/job.dart';
import '../../data/services/location_service.dart';

class NearbyJobsMapScreen extends ConsumerStatefulWidget {
  const NearbyJobsMapScreen({super.key});

  @override
  ConsumerState<NearbyJobsMapScreen> createState() =>
      _NearbyJobsMapScreenState();
}

class _CityJobSearch extends ConsumerStatefulWidget {
  const _CityJobSearch({required this.onUseLocation});
  final VoidCallback onUseLocation;

  @override
  ConsumerState<_CityJobSearch> createState() => _CityJobSearchState();
}

class _CityJobSearchState extends ConsumerState<_CityJobSearch> {
  final _controller = TextEditingController();
  String? _city;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    final city = _controller.text.trim();
    setState(() {
      _error = city.length < 2 ? 'Enter at least two characters.' : null;
      _city = _error == null ? city.toLowerCase() : null;
    });
    if (_city != null) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _city == null ? null : ref.watch(cityJobsProvider(_city!));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: 'City or location',
            errorText: _error,
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 12, children: [
          FilledButton(onPressed: _search, child: const Text('Search')),
          TextButton(
              onPressed: widget.onUseLocation,
              child: const Text('Use device location')),
        ]),
        if (jobs != null) ...[
          const SizedBox(height: 16),
          jobs.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => DataLoadError(
              error: error,
              onRetry: () => ref.invalidate(cityJobsProvider(_city!)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const Text('No jobs found in this location.');
              }
              return Column(children: [
                for (final job in items)
                  ListTile(
                    title: Text(job.title),
                    subtitle: Text('${job.companyName} · ${job.location}'),
                    onTap: () => context.push('/jobs/${job.id}'),
                  ),
              ]);
            },
          ),
        ],
      ],
    );
  }
}

class _NearbyJobsMapScreenState extends ConsumerState<NearbyJobsMapScreen>
    with WidgetsBindingObserver {
  static const _locationConsentKey = 'job_hub_location_consent';

  double _selectedRadius = 10;
  LatLng? _searchCenter;
  LatLng? _mapCenter;
  bool _locationEnabled = false;
  bool _hasConsented = false;
  bool _manualSearch = false;
  bool _waitingForSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restoreLocationAccess());
  }

  Future<void> _restoreLocationAccess() async {
    var consented = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      consented = prefs.getBool(_locationConsentKey) ?? false;
    } catch (_) {
      // SharedPreferences may be unavailable in isolated widget tests.
    }

    if (consented) {
      if (!mounted || _manualSearch) return;
      setState(() {
        _hasConsented = true;
        _locationEnabled = true;
      });
      return;
    }

    var permissionGranted = false;
    try {
      final platform = ref.read(locationServiceProvider).platform;
      final servicesEnabled = await platform.servicesEnabled();
      if (servicesEnabled) {
        final permission = await platform.checkPermission();
        permissionGranted = permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always;
      }
    } catch (_) {
      // Geolocator platform channel may be unavailable in widget tests.
    }

    if (!mounted || _manualSearch) return;
    if (permissionGranted) {
      setState(() {
        _hasConsented = true;
        _locationEnabled = true;
      });
      unawaited(_persistLocationConsent());
    }
  }

  Future<void> _persistLocationConsent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_locationConsentKey, true);
    } catch (_) {
      // Ignore storage failures when persisting consent.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForSettings) {
      _waitingForSettings = false;
      _refreshLocation();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Jobs'),
        actions: [
          if (_locationEnabled && !_manualSearch)
            IconButton(
              onPressed: _refreshLocation,
              icon: const Icon(Icons.my_location),
              tooltip: 'Refresh location',
            ),
        ],
      ),
      body: _manualSearch
          ? _CityJobSearch(onUseLocation: _showRationale)
          : !_locationEnabled
              ? _buildLocationIntro()
              : _buildLocationContent(ref.watch(currentLocationProvider)),
    );
  }

  Widget _buildLocationContent(AsyncValue<Position> locationAsync) {
    return locationAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stackTrace) => _buildLocationError(error),
      data: (position) {
        final deviceLocation = LatLng(position.latitude, position.longitude);
        final searchCenter = _searchCenter ?? deviceLocation;
        final params = NearbyJobsParams(
          latitude: searchCenter.latitude,
          longitude: searchCenter.longitude,
          radiusInKm: _selectedRadius,
        );
        final nearbyJobsAsync = ref.watch(nearbyJobsProvider(params));

        return Column(
          children: [
            _buildRadiusSelector(searchCenter),
            Expanded(
              child: Stack(
                children: [
                  nearbyJobsAsync.when(
                    loading: () => _buildMap(position, const []),
                    error: (error, stackTrace) => _buildMap(position, const []),
                    data: (jobs) => _buildMap(position, jobs),
                  ),
                  nearbyJobsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (error, stackTrace) => Card(
                      child: DataLoadError(
                        error: error,
                        onRetry: () =>
                            ref.invalidate(nearbyJobsProvider(params)),
                      ),
                    ),
                    data: (jobs) => jobs.isEmpty
                        ? _buildMessage(
                            'No jobs found within '
                            '${_selectedRadius.toStringAsFixed(0)} km. '
                            'Pan the map to the job area, then tap '
                            '“Search this area”. Vacancies must have a map '
                            'pin to appear.',
                          )
                        : _buildMessage(
                            'Found ${jobs.length} nearby '
                            '${jobs.length == 1 ? 'job' : 'jobs'} within '
                            '${_selectedRadius.toStringAsFixed(0)} km. '
                            'Tap a red pin to view details.',
                          ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FilledButton.icon(
                      onPressed: _searchMapArea,
                      icon: const Icon(Icons.search),
                      label: const Text('Search this area'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLocationIntro() => _locationPanel(
        icon: Icons.location_searching,
        title: 'Find jobs near you',
        message:
            'Use your location to search nearby vacancies, or search by city.',
        actions: [
          FilledButton(
              onPressed: _showRationale,
              child: const Text('Use device location')),
          TextButton(
              onPressed: _useCitySearch, child: const Text('Search by city')),
        ],
      );

  Future<void> _showRationale() async {
    if (_hasConsented) {
      setState(() {
        _manualSearch = false;
        _locationEnabled = true;
      });
      ref.invalidate(currentLocationProvider);
      return;
    }

    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Allow location for nearby jobs?'),
        content: const Text(
          'JobHub uses your current coordinates to search for nearby vacancies. '
          'You can search by city instead.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Search by city')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue')),
        ],
      ),
    );
    if (!mounted || accepted == null) return;
    setState(() {
      _hasConsented = accepted;
      _manualSearch = !accepted;
      _locationEnabled = accepted;
    });
    if (accepted) {
      unawaited(_persistLocationConsent());
      ref.invalidate(currentLocationProvider);
    }
  }

  void _useCitySearch() => setState(() => _manualSearch = true);

  Widget _locationPanel({
    required IconData icon,
    required String title,
    required String message,
    required List<Widget> actions,
  }) =>
      LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 48)
                          .clamp(0, double.infinity)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 48),
                      const SizedBox(height: 16),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          children: actions),
                    ],
                  ),
                ),
              ));

  Widget _buildRadiusSelector(LatLng searchCenter) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Icon(Icons.radar),
              const Text('Search radius:'),
              DropdownButton<double>(
                value: _selectedRadius,
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 km')),
                  DropdownMenuItem(value: 10, child: Text('10 km')),
                  DropdownMenuItem(value: 20, child: Text('20 km')),
                  DropdownMenuItem(value: 50, child: Text('50 km')),
                  DropdownMenuItem(value: 100, child: Text('100 km')),
                  DropdownMenuItem(value: 250, child: Text('250 km')),
                  DropdownMenuItem(value: 500, child: Text('500 km')),
                  DropdownMenuItem(value: 1000, child: Text('1000 km')),
                ],
                onChanged: (radius) {
                  if (radius != null) {
                    setState(() {
                      _selectedRadius = radius;
                    });
                  }
                },
              ),
            ],
          ),
          Text(
            'Searching around ${searchCenter.latitude.toStringAsFixed(5)}, '
            '${searchCenter.longitude.toStringAsFixed(5)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildMap(Position position, List<Job> jobs) {
    final deviceLocation = LatLng(position.latitude, position.longitude);
    _mapCenter ??= deviceLocation;

    return FlutterMap(
      options: MapOptions(
        initialCenter: deviceLocation,
        initialZoom: 13,
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) _mapCenter = camera.center;
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.smny.job_hub',
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: LatLng(
                position.latitude,
                position.longitude,
              ),
              width: 45,
              height: 45,
              child: const Icon(
                Icons.my_location,
                color: Colors.blue,
                size: 35,
              ),
            ),
            for (final job in jobs)
              Marker(
                point: LatLng(
                  job.latitude!,
                  job.longitude!,
                ),
                width: 50,
                height: 50,
                child: Semantics(
                  button: true,
                  label: 'Open job: ${job.title}',
                  child: GestureDetector(
                    onTap: () {
                      context.push('/jobs/${job.id}');
                    },
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const RichAttributionWidget(
          attributions: [
            TextSourceAttribution(
              'OpenStreetMap contributors',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMessage(String message) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          color: Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(message, textAlign: TextAlign.center),
            ]),
          ),
        ),
      ),
    );
  }

  void _searchMapArea() {
    final center = _mapCenter ?? _searchCenter;
    if (center == null) return;

    setState(() => _searchCenter = center);
  }

  Widget _buildLocationError(Object error) {
    final kind =
        error is LocationFailure ? error.kind : LocationFailureKind.unavailable;
    final message = switch (kind) {
      LocationFailureKind.denied =>
        'Location permission was denied. Try again or search by city.',
      LocationFailureKind.deniedForever =>
        'Location permission is blocked. Enable it in app settings.',
      LocationFailureKind.serviceDisabled =>
        'Location services are off. Enable them in device settings.',
      LocationFailureKind.unavailable =>
        'Your location could not be found. Try again or search by city.',
    };
    return _locationPanel(
      icon: Icons.location_off,
      title: 'Unable to get your location',
      message: message,
      actions: [
        if (kind == LocationFailureKind.deniedForever)
          FilledButton(
              onPressed: () => _openSettings(app: true),
              child: const Text('Open app settings')),
        if (kind == LocationFailureKind.serviceDisabled)
          FilledButton(
              onPressed: () => _openSettings(app: false),
              child: const Text('Open location settings')),
        TextButton(onPressed: _refreshLocation, child: const Text('Try again')),
        TextButton(
            onPressed: _useCitySearch, child: const Text('Search by city')),
      ],
    );
  }

  Future<void> _openSettings({required bool app}) async {
    final platform = ref.read(locationServiceProvider).platform;
    _waitingForSettings = true;
    try {
      final opened = app
          ? await platform.openAppSettings()
          : await platform.openLocationSettings();
      if (opened) return;
    } catch (_) {
      // Some devices cannot open settings from the app.
    }
    if (!mounted) return;
    _waitingForSettings = false;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open device settings.')),
    );
  }

  void _refreshLocation() {
    setState(() {
      _searchCenter = null;
      _mapCenter = null;
    });
    ref.invalidate(currentLocationProvider);
    ref.invalidate(nearbyJobsProvider);
  }
}
