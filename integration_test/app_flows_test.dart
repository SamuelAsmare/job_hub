import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app;
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/domain/repositories/auth_repository.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/employer/domain/models/employer_profile.dart';
import 'package:job_hub/features/employer/domain/repositories/employer_repository.dart';
import 'package:job_hub/features/employer/presentation/providers/employer_provider.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/domain/repositories/job_repository.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:job_hub/features/notifications/presentation/providers/notification_provider.dart';
import 'package:job_hub/features/saved_jobs/data/repositories/saved_job_repository_impl.dart';
import 'package:job_hub/features/saved_jobs/presentation/providers/saved_job_provider.dart';
import 'package:job_hub/main.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._userToReturn);

  User? _userToReturn;

  @override
  Future<User?> getCurrentUser() async => _userToReturn;

  @override
  Future<User?> login(String email, String password) async => _userToReturn;

  @override
  Future<void> logout() async {
    _userToReturn = null;
  }

  @override
  Future<User?> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async =>
      _userToReturn;
}

class _FakeJobRepository implements JobRepository {
  _FakeJobRepository(this._jobs);

  final List<Job> _jobs;

  @override
  Future<Job?> getJobById(String jobId) async {
    for (final job in _jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  @override
  Future<List<Job>> getJobs() async => _jobs;

  @override
  Future<List<Job>> getJobsByEmployer(String employerId) async =>
      _jobs.where((job) => job.employerId == employerId).toList();

  @override
  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async =>
      _jobs;

  @override
  Future<List<Job>> searchJobs(String query) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return _jobs;
    return _jobs
        .where((job) => job.title.toLowerCase().contains(normalized))
        .toList();
  }
}

class _FakeEmployerRepository implements EmployerRepository {
  _FakeEmployerRepository(this._vacancies);

  final List<Job> _vacancies;

  @override
  Future<Job> createVacancy(Job vacancy) async {
    _vacancies.add(vacancy);
    return vacancy;
  }

  @override
  Future<void> deleteVacancy({
    required String employerId,
    required String vacancyId,
  }) async {
    _vacancies.removeWhere((job) => job.id == vacancyId);
  }

  @override
  Future<EmployerProfile?> getEmployerProfile(String employerId) async {
    return EmployerProfile(
      employerId: employerId,
      companyName: 'Addis Tech',
      industry: 'Technology',
      description: 'Mobile software studio',
      location: 'Bole, Addis Ababa',
    );
  }

  @override
  Future<List<Job>> getVacancies(String employerId) async => _vacancies;

  @override
  Future<Job?> getVacancyById({
    required String employerId,
    required String vacancyId,
  }) async {
    for (final job in _vacancies) {
      if (job.id == vacancyId) return job;
    }
    return null;
  }

  @override
  Future<void> saveEmployerProfile(EmployerProfile profile) async {}

  @override
  Future<void> updateVacancy(Job vacancy, {String? status}) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final sampleJob = Job(
    id: 'job_1',
    employerId: 'emp_1',
    title: 'Senior Flutter Engineer',
    companyName: 'Addis Tech',
    description: 'Build cross-platform mobile apps.',
    requirements: const ['Dart', 'Flutter', 'Riverpod'],
    location: 'Addis Ababa',
    salary: 'ETB 45,000',
    employmentType: 'Full-Time',
    postedAt: DateTime(2026, 12, 20),
  );

  group('JobHub Main User Stories Integration', () {
    testWidgets('US1 & US2: Guest signs in as Job Seeker and sees home feed',
        (tester) async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('notifications').doc('notif_1').set({
        'id': 'notif_1',
        'userId': 'seeker_1',
        'title': 'Application Update',
        'message': 'You were shortlisted!',
        'type': 'application_status',
        'isRead': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 21)),
      });

      const seekerUser = User(
        id: 'seeker_1',
        fullName: 'Abebe Kebede',
        email: 'abebe@example.com',
        role: UserRole.jobSeeker,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider
                .overrideWithValue(_FakeAuthRepository(seekerUser)),
            jobRepositoryProvider.overrideWithValue(
              _FakeJobRepository([sampleJob]),
            ),
            savedJobRepositoryProvider.overrideWithValue(
              SavedJobRepositoryImpl(firestore: firestore),
            ),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepositoryImpl(firestore: firestore),
            ),
          ],
          child: const JobHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Find Your Next Opportunity'), findsOneWidget);

      await tester.ensureVisible(find.text('Sign In'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'abebe@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Password123!',
      );
      final submitButton = find.byType(FilledButton);
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Senior Flutter Engineer'), findsWidgets);
    });

    testWidgets('US5: Employer session loads EmployerDashboardScreen vacancies',
        (tester) async {
      final firestore = FakeFirebaseFirestore();
      const employerUser = User(
        id: 'emp_1',
        fullName: 'Addis Tech HR',
        email: 'hr@addistech.com',
        role: UserRole.employer,
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider
              .overrideWithValue(_FakeAuthRepository(employerUser)),
          employerRepositoryProvider.overrideWithValue(
            _FakeEmployerRepository([sampleJob]),
          ),
          savedJobRepositoryProvider.overrideWithValue(
            SavedJobRepositoryImpl(firestore: firestore),
          ),
          notificationRepositoryProvider.overrideWithValue(
            NotificationRepositoryImpl(firestore: firestore),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.read(app.appSessionProvider.notifier).signIn(
            userId: 'emp_1',
            role: app.UserRole.employer,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const JobHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Senior Flutter Engineer'), findsWidgets);
    });
  });
}
