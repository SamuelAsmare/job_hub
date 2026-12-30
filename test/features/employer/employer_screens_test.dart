import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/features/employer/domain/models/employer_profile.dart';
import 'package:job_hub/features/employer/domain/repositories/employer_repository.dart';
import 'package:job_hub/features/employer/presentation/providers/employer_provider.dart';
import 'package:job_hub/features/employer/presentation/screens/employer_dashboard_screen.dart';
import 'package:job_hub/features/employer/presentation/screens/post_vacancy_screen.dart';
import 'package:job_hub/features/employer/presentation/screens/vacancy_details_screen.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';

class _FakeEmployerRepository implements EmployerRepository {
  _FakeEmployerRepository({
    this.profile,
    this.vacancies = const [],
    this.shouldThrow = false,
  });

  final EmployerProfile? profile;
  final List<Job> vacancies;
  final bool shouldThrow;

  @override
  Future<EmployerProfile?> getEmployerProfile(String employerId) async {
    if (shouldThrow) throw Exception('Profile error');
    return profile;
  }

  @override
  Future<void> saveEmployerProfile(EmployerProfile profile) async {}

  @override
  Future<List<Job>> getVacancies(String employerId) async {
    if (shouldThrow) throw Exception('Network failure');
    return vacancies;
  }

  @override
  Future<Job?> getVacancyById({
    required String employerId,
    required String vacancyId,
  }) async {
    if (shouldThrow) throw Exception('Load failure');
    for (final job in vacancies) {
      if (job.id == vacancyId) return job;
    }
    return null;
  }

  @override
  Future<Job> createVacancy(Job vacancy) async => vacancy.copyWith(id: 'new_1');

  @override
  Future<void> updateVacancy(Job vacancy, {String? status}) async {}

  @override
  Future<void> deleteVacancy({
    required String employerId,
    required String vacancyId,
  }) async {}
}

void main() {
  final sampleProfile = const EmployerProfile(
    employerId: 'emp_1',
    companyName: 'Canonical Addis Co',
    industry: 'Technology',
    description: 'Building software',
  );

  final sampleJob = Job(
    id: 'job_1',
    title: 'Senior Flutter Developer',
    companyName: 'Old Job Co',
    location: 'Addis Ababa',
    description: 'Lead mobile engineering',
    requirements: const ['Flutter', 'Riverpod'],
    employmentType: 'Full-time',
    postedAt: DateTime.utc(2026, 12, 20),
    employerId: 'emp_1',
  );

  testWidgets('EmployerDashboardScreen renders loading state while vacancies load',
      (tester) async {
    final completer = Completer<List<Job>>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerProfileProvider('emp_1').overrideWith((_) async => sampleProfile),
          employerVacanciesProvider('emp_1').overrideWith((_) => completer.future),
        ],
        child: const MaterialApp(home: EmployerDashboardScreen()),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('EmployerDashboardScreen shows sign-in prompt when unauthenticated', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(home: EmployerDashboardScreen()),
      ),
    );

    expect(
      find.text('Please sign in as an employer to manage vacancies.'),
      findsOneWidget,
    );
  });

  testWidgets('EmployerDashboardScreen renders empty state and error retry state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerRepositoryProvider.overrideWithValue(
            _FakeEmployerRepository(profile: sampleProfile, vacancies: const []),
          ),
        ],
        child: const MaterialApp(home: EmployerDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Canonical Addis Co'), findsOneWidget);
    expect(find.text('No vacancies yet'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerRepositoryProvider.overrideWithValue(
            _FakeEmployerRepository(shouldThrow: true),
          ),
        ],
        child: const MaterialApp(home: EmployerDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not load vacancies:'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('VacancyDetailsScreen aligns company name with employerProfiles', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerRepositoryProvider.overrideWithValue(
            _FakeEmployerRepository(
              profile: sampleProfile,
              vacancies: [sampleJob],
            ),
          ),
        ],
        child: const MaterialApp(
          home: VacancyDetailsScreen(vacancyId: 'job_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Senior Flutter Developer'), findsOneWidget);
    expect(find.text('Canonical Addis Co'), findsOneWidget);
  });

  testWidgets('PostVacancyScreen pre-fills company name from employerProfiles', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employerIdProvider.overrideWithValue('emp_1'),
          employerRepositoryProvider.overrideWithValue(
            _FakeEmployerRepository(profile: sampleProfile),
          ),
        ],
        child: const MaterialApp(home: PostVacancyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Canonical Addis Co'), findsOneWidget);
  });
}
