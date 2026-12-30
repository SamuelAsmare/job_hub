import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app;
import 'package:job_hub/features/applications/domain/models/application.dart';
import 'package:job_hub/features/applications/domain/repositories/application_repository.dart';
import 'package:job_hub/features/applications/presentation/providers/application_provider.dart';
import 'package:job_hub/features/applications/presentation/screens/apply_job_screen.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/domain/repositories/auth_repository.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:job_hub/features/employer/domain/models/employer_profile.dart';
import 'package:job_hub/features/employer/domain/repositories/employer_repository.dart';
import 'package:job_hub/features/employer/presentation/providers/employer_provider.dart';
import 'package:job_hub/features/jobs/domain/models/ai_job_summary.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';
import 'package:job_hub/features/jobs/domain/repositories/ai_summary_repository.dart';
import 'package:job_hub/features/jobs/domain/repositories/job_repository.dart';
import 'package:job_hub/features/jobs/presentation/providers/ai_summary_provider.dart';
import 'package:job_hub/features/jobs/presentation/providers/job_provider.dart';
import 'package:job_hub/features/jobs/presentation/screens/job_details_screen.dart';
import 'package:job_hub/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:job_hub/features/notifications/presentation/providers/notification_provider.dart';
import 'package:job_hub/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:job_hub/features/profile/domain/models/job_seeker_profile.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';
import 'package:job_hub/features/saved_jobs/data/repositories/saved_job_repository_impl.dart';
import 'package:job_hub/features/saved_jobs/presentation/providers/saved_job_provider.dart';
import 'package:job_hub/features/saved_jobs/presentation/screens/saved_jobs_screen.dart';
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

class _FakeApplicationRepository implements ApplicationRepository {
  final List<Application> submitted = [];

  @override
  Future<void> submitApplication(Application application) async {
    submitted.add(application);
  }

  @override
  Future<List<Application>> getApplications() async => submitted;

  @override
  Future<Application?> getApplicationById(String id) async {
    for (final appItem in submitted) {
      if (appItem.id == id) return appItem;
    }
    return null;
  }

  @override
  Future<List<Application>> getApplicationsByApplicant(
    String applicantId,
  ) async =>
      submitted.where((a) => a.applicantId == applicantId).toList();

  @override
  Future<List<Application>> getApplicationsByJob(String jobId) async =>
      submitted.where((a) => a.jobId == jobId).toList();

  @override
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status, {
    String? employerFeedback,
  }) async {
    return submitted.first;
  }

  @override
  Future<bool> hasAlreadyApplied(String jobId, String applicantId) async =>
      submitted.any((a) => a.jobId == jobId && a.applicantId == applicantId);
}

class _FakeAiSummaryRepository implements AiSummaryRepository {
  @override
  Future<AiJobSummary> summarize({
    required String jobId,
    required String title,
    required String description,
    required List<String> requirements,
  }) async {
    return const AiJobSummary(
      overview: 'Build mobile apps with Flutter and Riverpod.',
      keyRequirements: ['3+ years Flutter experience'],
      skills: ['Dart', 'Flutter', 'Riverpod'],
      usedFallback: false,
    );
  }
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

    testWidgets('US4: Job Seeker submits an application with saved CV',
        (tester) async {
      final applicationRepo = _FakeApplicationRepository();
      const seekerUser = User(
        id: 'seeker_1',
        fullName: 'Abebe Kebede',
        email: 'abebe@example.com',
        role: UserRole.jobSeeker,
      );
      const seekerProfile = JobSeekerProfile(
        userId: 'seeker_1',
        bio: 'Mobile engineer',
        skills: ['Dart', 'Flutter'],
        cvUrl: 'https://example.com/abebe_cv.pdf',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider
                .overrideWithValue(_FakeAuthRepository(seekerUser)),
            profileProvider.overrideWith((ref) async => seekerProfile),
            applicationRepositoryProvider.overrideWithValue(applicationRepo),
          ],
          child: MaterialApp(
            home: ApplyJobScreen(
              job: sampleJob,
              applicantId: 'seeker_1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'I have 3 years of Flutter experience.',
      );
      final applyButton = find.text('Submit Application');
      await tester.ensureVisible(applyButton);
      await tester.tap(applyButton);
      await tester.pumpAndSettle();

      expect(applicationRepo.submitted, hasLength(1));
      expect(applicationRepo.submitted.first.jobId, 'job_1');
      expect(applicationRepo.submitted.first.applicantId, 'seeker_1');
      expect(
        applicationRepo.submitted.first.coverLetter,
        'I have 3 years of Flutter experience.',
      );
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

    testWidgets('US7: Job Seeker views saved jobs and notifications from Firestore',
        (tester) async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('savedJobs').doc('seeker_1_job_1').set({
        'id': 'seeker_1_job_1',
        'userId': 'seeker_1',
        'jobId': 'job_1',
        'savedAt': Timestamp.fromDate(DateTime(2026, 12, 21)),
      });
      await firestore.collection('notifications').doc('notif_1').set({
        'id': 'notif_1',
        'userId': 'seeker_1',
        'title': 'Application Shortlisted',
        'message': 'Addis Tech shortlisted your application.',
        'type': 'application_status',
        'isRead': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 21)),
      });

      final container = ProviderContainer(
        overrides: [
          app.currentUserIdProvider.overrideWithValue('seeker_1'),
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
      );
      addTearDown(container.dispose);

      container.read(app.appSessionProvider.notifier).signIn(
            userId: 'seeker_1',
            role: app.UserRole.jobSeeker,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SavedJobsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('job_1'), findsWidgets);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: NotificationsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Application Shortlisted'), findsOneWidget);
    });

    testWidgets('US3: Job Details generates AI summary after user consent',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            jobRepositoryProvider.overrideWithValue(
              _FakeJobRepository([sampleJob]),
            ),
            aiSummaryRepositoryProvider
                .overrideWithValue(_FakeAiSummaryRepository()),
            savedJobRepositoryProvider.overrideWithValue(
              SavedJobRepositoryImpl(firestore: FakeFirebaseFirestore()),
            ),
          ],
          child: MaterialApp(
            home: JobDetailsScreen(jobId: sampleJob.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final generateBtn = find.text('Generate');
      await tester.ensureVisible(generateBtn);
      await tester.tap(generateBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(
        find.text('Build mobile apps with Flutter and Riverpod.'),
        findsOneWidget,
      );
    });
  });
}
