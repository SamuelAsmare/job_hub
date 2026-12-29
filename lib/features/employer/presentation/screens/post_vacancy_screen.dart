import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/router/route_names.dart';
import '../../../jobs/domain/models/job.dart';
import '../../../jobs/presentation/providers/job_provider.dart';
import '../providers/employer_provider.dart';

class PostVacancyScreen extends ConsumerStatefulWidget {
  const PostVacancyScreen({
    super.key,
    this.vacancyId,
  });

  final String? vacancyId;

  @override
  ConsumerState<PostVacancyScreen> createState() => _PostVacancyScreenState();
}

class _PostVacancyScreenState extends ConsumerState<PostVacancyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _companyController = TextEditingController();
  final _locationController = TextEditingController();
  final _salaryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _requirementsController = TextEditingController();

  final _skillsController = TextEditingController();
  String _experienceLevel = 'Entry-level';
  String _workMode = 'On-site';
  String _employmentType = 'Full-time';
  double? _latitude;
  double? _longitude;
  DateTime? _deadline;
  bool _isSaving = false;
  bool _initialized = false;

  bool get _isEditing => widget.vacancyId != null;

  @override
  void dispose() {
    _titleController.dispose();
    _companyController.dispose();
    _locationController.dispose();
    _salaryController.dispose();
    _skillsController.dispose();
    _descriptionController.dispose();
    _requirementsController.dispose();
    super.dispose();
  }

  void _populateForm(Job job) {
    if (_initialized) return;

    _titleController.text = job.title;
    _companyController.text = job.companyName;
    _locationController.text = job.location;
    _salaryController.text = job.salary ?? '';
    _descriptionController.text = job.description;
    _requirementsController.text = job.requirements.join('\n');
    _employmentType = job.employmentType;
    _experienceLevel = job.experienceLevel;
    _workMode = job.workMode;
    _skillsController.text = job.skills.join(', ');
    _latitude = job.latitude;
    _longitude = job.longitude;
    _deadline = job.deadline?.toLocal();
    _initialized = true;
  }

  Future<void> _save() async {
    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Choose the vacancy location on the map before publishing.',
          ),
        ),
      );
      return;
    }

    if (_deadline == null || !_deadline!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a future application deadline.')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final employerId = ref.read(employerIdProvider);
    if (employerId == null || employerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in as an employer first.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final repository = ref.read(employerRepositoryProvider);

      final existing = _isEditing
          ? await repository.getVacancyById(
              employerId: employerId,
              vacancyId: widget.vacancyId!,
            )
          : null;

      if (_isEditing && existing == null) {
        throw StateError('Vacancy not found or access denied.');
      }

      final vacancy = Job(
        id: existing?.id ?? '',
        title: _titleController.text.trim(),
        companyName: _companyController.text.trim(),
        location: _locationController.text.trim(),
        description: _descriptionController.text.trim(),
        requirements: _requirementsController.text
            .split('\n')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
        experienceLevel: _experienceLevel,
        workMode: _workMode,
        skills: _skillsController.text
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
        employmentType: _employmentType,
        salary: _salaryController.text.trim().isEmpty
            ? null
            : _salaryController.text.trim(),
        postedAt: existing?.postedAt ?? DateTime.now(),
        deadline: _deadline,
        employerId: employerId,
        latitude: _latitude,
        longitude: _longitude,
      );

      late final Job saved;

      if (_isEditing) {
        await repository.updateVacancy(vacancy);
        saved = vacancy;
      } else {
        saved = await repository.createVacancy(vacancy);
      }

      ref.invalidate(employerVacanciesProvider(employerId));
      ref.invalidate(jobsProvider);
      ref.invalidate(jobByIdProvider(saved.id));
      ref.invalidate(
        employerVacancyProvider((
          employerId: employerId,
          vacancyId: saved.id,
        )),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Vacancy updated successfully.'
                : 'Vacancy posted successfully.',
          ),
        ),
      );

      context.go(RouteNames.vacancyDetailsPath(saved.id));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save vacancy: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _selectMapLocation() async {
    late final LatLng initialCenter;
    if (_latitude != null && _longitude != null) {
      initialCenter = LatLng(_latitude!, _longitude!);
    } else {
      final useDevice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Choose vacancy location'),
          content: const Text(
            'Use your device location to center the map, or choose the job location manually.',
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Choose on map')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Use device location')),
          ],
        ),
      );
      if (!mounted || useDevice == null) return;
      // Start at Addis Ababa when choosing a location manually.
      var center = const LatLng(9.03, 38.74);
      if (useDevice) {
        try {
          final position = await ref.refresh(currentLocationProvider.future);
          center = LatLng(position.latitude, position.longitude);
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                    'Location unavailable. Choose the job location on the map.')),
          );
        }
      }
      initialCenter = center;
    }

    if (!mounted) return;
    final selectedLocation = await showDialog<LatLng>(
      context: context,
      builder: (_) => _VacancyLocationPicker(initialCenter: initialCenter),
    );
    if (selectedLocation == null || !mounted) return;

    setState(() {
      _latitude = selectedLocation.latitude;
      _longitude = selectedLocation.longitude;
    });
  }

  Future<void> _selectDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = DateTime(today.year + 10, 12, 31);
    final existingDate =
        _deadline == null ? null : DateUtils.dateOnly(_deadline!);
    final selected = await showDatePicker(
      context: context,
      initialDate: existingDate != null &&
              !existingDate.isBefore(today) &&
              !existingDate.isAfter(lastDate)
          ? existingDate
          : today,
      firstDate: today,
      lastDate: lastDate,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _deadline = DateTime(
        selected.year,
        selected.month,
        selected.day,
        23,
        59,
        59,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final employerId = ref.watch(employerIdProvider);
    if (employerId == null || employerId.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Vacancy' : 'Post Vacancy'),
        ),
        body: const Center(
          child: Text('Please sign in as an employer to post a vacancy.'),
        ),
      );
    }

    if (!_isEditing && !_initialized) {
      final profileAsync = ref.watch(employerProfileProvider(employerId));
      final profile = profileAsync.asData?.value;
      if (profile != null && _companyController.text.isEmpty) {
        _companyController.text = profile.companyName;
      }
    }

    final vacancyAsync = _isEditing
        ? ref.watch(
            employerVacancyProvider((
              employerId: employerId,
              vacancyId: widget.vacancyId!,
            )),
          )
        : null;

    if (_isEditing && !_initialized) {
      return vacancyAsync!.when(
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Edit Vacancy')),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, stack) => Scaffold(
          appBar: AppBar(title: const Text('Edit Vacancy')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Could not load vacancy: $error',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => ref.invalidate(
                      employerVacancyProvider((
                        employerId: employerId,
                        vacancyId: widget.vacancyId!,
                      )),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (job) {
          if (job == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Edit Vacancy')),
              body: const Center(child: Text('Vacancy not found.')),
            );
          }
          _populateForm(job);
          return _buildForm();
        },
      );
    }

    return _buildForm();
  }

  Widget _buildForm() {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Vacancy' : 'Post Vacancy'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(_titleController, 'Job Title'),
            _field(_companyController, 'Company Name'),
            _field(_locationController, 'Location'),
            OutlinedButton.icon(
              onPressed: _isSaving ? null : _selectMapLocation,
              icon: const Icon(Icons.location_on_outlined),
              label: Text(
                _latitude == null ? 'Set map location' : 'Change map location',
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 16),
              child: Text(
                _latitude == null
                    ? 'A map pin is required for this vacancy to appear in Nearby Jobs.'
                    : 'Map pin selected: ${_latitude!.toStringAsFixed(5)}, '
                        '${_longitude!.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _employmentType,
              decoration: const InputDecoration(
                labelText: 'Employment Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                'Full-time',
                'Part-time',
                'Contract',
                'Internship',
                'Remote',
              ].map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _employmentType = value);
                }
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _experienceLevel,
              decoration: const InputDecoration(
                  labelText: 'Experience Level', border: OutlineInputBorder()),
              items: const ['Entry-level', 'Mid-level', 'Senior', 'Internship']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => setState(() => _experienceLevel = v!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _workMode,
              decoration: const InputDecoration(
                  labelText: 'Work Mode', border: OutlineInputBorder()),
              items: const ['On-site', 'Hybrid', 'Remote']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => setState(() => _workMode = v!),
            ),
            const SizedBox(height: 16),
            _field(_skillsController, 'Skills (comma separated)'),
            _field(
                _salaryController, 'Salary in ETB (optional, e.g. 30,000 Birr)',
                required: false),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _selectDeadline,
                    icon: const Icon(Icons.event_outlined),
                    label: Text(_deadline == null
                        ? 'Set application deadline (required)'
                        : 'Deadline: ${MaterialLocalizations.of(context).formatMediumDate(_deadline!)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _field(
              _descriptionController,
              'Job Description',
              maxLines: 5,
            ),
            _field(
              _requirementsController,
              'Requirements (one per line)',
              maxLines: 5,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isEditing ? 'Save Changes' : 'Publish Vacancy'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        stylusHandwritingEnabled: false,
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                ? 'This field is required'
                : null
            : null,
      ),
    );
  }
}

class _VacancyLocationPicker extends StatefulWidget {
  const _VacancyLocationPicker({required this.initialCenter});

  final LatLng initialCenter;

  @override
  State<_VacancyLocationPicker> createState() => _VacancyLocationPickerState();
}

class _VacancyLocationPickerState extends State<_VacancyLocationPicker> {
  late LatLng _selectedLocation = widget.initialCenter;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pin vacancy location'),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width * 0.8,
        height: 380,
        child: Column(
          children: [
            Expanded(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: widget.initialCenter,
                  initialZoom: 15,
                  onTap: (_, location) {
                    setState(() => _selectedLocation = location);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.smny.job_hub',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedLocation,
                        width: 48,
                        height: 48,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 44,
                        ),
                      ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the map to place the pin at the job location.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _selectedLocation),
          child: const Text('Use this location'),
        ),
      ],
    );
  }
}
