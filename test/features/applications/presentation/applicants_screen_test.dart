import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/core/providers/api_client_provider.dart';
import 'package:job_hub/features/applications/domain/models/application.dart';
import 'package:job_hub/features/applications/domain/repositories/application_repository.dart';
import 'package:job_hub/features/applications/presentation/providers/application_provider.dart';
import 'package:job_hub/features/employer/presentation/screens/applicants_screen.dart';
import 'package:job_hub/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:job_hub/features/profile/presentation/providers/profile_provider.dart';

class _FakeProfileRemoteDataSource extends ProfileRemoteDataSource {
  _FakeProfileRemoteDataSource()
      : super(
          ApiClient(
            httpClient: MockClient((_) async => http.Response('{}', 404)),
            tokenProvider: () async => 'test-token',
            baseUrl: 'https://example.com/api',
          ),
        );

  @override
  Future<Map<String, dynamic>> getSeekerProfileByUserId(String userId) async =>
      const {};
}

class FakeApplicationRepository implements ApplicationRepository {
  FakeApplicationRepository({
    required this.applications,
    this.error,
  });

  final List<Application> applications;
  final Object? error;
  ApplicationStatus? updatedStatus;

  @override
  Future<List<Application>> getApplicationsByJob(String jobId) async {
    if (error != null) throw error!;
    return applications.where((item) => item.jobId == jobId).toList();
  }

  @override
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status, {
    String? employerFeedback,
  }) async {
    updatedStatus = status;
    return applications
        .firstWhere((item) => item.id == applicationId)
        .copyWith(status: status);
  }

  @override
  Future<List<Application>> getApplications() async => applications;

  @override
  Future<Application?> getApplicationById(String id) async =>
      applications.where((item) => item.id == id).firstOrNull;

  @override
  Future<List<Application>> getApplicationsByApplicant(
          String applicantId) async =>
      applications.where((item) => item.applicantId == applicantId).toList();

  @override
  Future<void> submitApplication(Application application) async {}

  @override
  Future<bool> hasAlreadyApplied(String jobId, String applicantId) async =>
      applications.any(
        (item) => item.jobId == jobId && item.applicantId == applicantId,
      );
}

Application application(
        {ApplicationStatus status = ApplicationStatus.pending}) =>
    Application(
      id: 'job_1_seeker_1',
      jobId: 'job_1',
      jobTitle: 'Flutter Developer',
      companyName: 'Acme',
      applicantId: 'seeker_1',
      employerId: 'emp_1',
      cvReference: 'resume.pdf',
      cvFileName: 'resume.pdf',
      coverLetter: 'Hello',
      appliedAt: DateTime.utc(2026, 12, 20),
      status: status,
    );

void main() {
  for (final decision in [
    ApplicationStatus.accepted,
    ApplicationStatus.rejected,
    ApplicationStatus.pending,
  ]) {
    testWidgets('review dialog can mark an application ${decision.name}',
        (tester) async {
      final repository = FakeApplicationRepository(applications: [
        application(
            status: decision == ApplicationStatus.pending
                ? ApplicationStatus.accepted
                : ApplicationStatus.pending)
      ]);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          applicationRepositoryProvider.overrideWithValue(repository),
          profileRemoteDataSourceProvider
              .overrideWithValue(_FakeProfileRemoteDataSource()),
        ],
        child: const MaterialApp(home: ApplicantsScreen(vacancyId: 'job_1')),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('seeker_1'));
      await tester.pumpAndSettle();
      expect(find.text('Enable messaging'), findsOneWidget);
      await tester.tap(find.text(decision == ApplicationStatus.accepted
          ? 'Accept'
          : decision == ApplicationStatus.rejected
              ? 'Reject'
              : 'Pending'));
      await tester.pumpAndSettle();
      expect(repository.updatedStatus, decision);
    });
  }

  testWidgets('employer can enable messaging for an application',
      (tester) async {
    final repository = FakeApplicationRepository(applications: [application()]);
    http.Request? sent;
    final client = ApiClient(
      tokenProvider: () async => 'employer-token',
      baseUrl: 'https://example.com/api',
      httpClient: MockClient((request) async {
        if (request.method == 'PATCH') sent = request;
        return http.Response('{"success":true,"data":{"enabled":true}}', 200);
      }),
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        applicationRepositoryProvider.overrideWithValue(repository),
        apiClientProvider.overrideWithValue(client),
      ],
      child: const MaterialApp(home: ApplicantsScreen(vacancyId: 'job_1')),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('seeker_1'));
    await tester.pumpAndSettle();
    expect(
        find.text('Messaging is closed until you enable it.'), findsOneWidget);
    await tester.tap(find.text('Enable messaging'));
    await tester.pumpAndSettle();
    expect(sent?.method, 'PATCH');
    expect(sent?.url.path,
        endsWith('/messages/applications/job_1_seeker_1/permission'));
    expect(jsonDecode(sent!.body), {'enabled': true});
    expect(sent!.headers['Authorization'], 'Bearer employer-token');
  });

  testWidgets('shows empty state when there are no applicants', (tester) async {
    final repository = FakeApplicationRepository(applications: const []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationRepositoryProvider.overrideWithValue(repository),
          profileRemoteDataSourceProvider
              .overrideWithValue(_FakeProfileRemoteDataSource()),
        ],
        child: const MaterialApp(
          home: ApplicantsScreen(vacancyId: 'job_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No applicants yet'), findsOneWidget);
  });

  testWidgets('shows error and retry for applicant fetch failure',
      (tester) async {
    final repository = FakeApplicationRepository(
      applications: const [],
      error: Exception('network down'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationRepositoryProvider.overrideWithValue(repository),
          profileRemoteDataSourceProvider
              .overrideWithValue(_FakeProfileRemoteDataSource()),
        ],
        child: const MaterialApp(
          home: ApplicantsScreen(vacancyId: 'job_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not load applicants'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('shows loading then applicant success state', (tester) async {
    final repository = FakeApplicationRepository(
      applications: [application()],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationRepositoryProvider.overrideWithValue(repository),
          profileRemoteDataSourceProvider
              .overrideWithValue(_FakeProfileRemoteDataSource()),
        ],
        child: const MaterialApp(
          home: ApplicantsScreen(vacancyId: 'job_1'),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('seeker_1'), findsWidgets);
  });

  testWidgets('updates application status', (tester) async {
    final repository = FakeApplicationRepository(applications: [application()]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationRepositoryProvider.overrideWithValue(repository),
          profileRemoteDataSourceProvider
              .overrideWithValue(_FakeProfileRemoteDataSource()),
        ],
        child: const MaterialApp(
          home: ApplicantsScreen(vacancyId: 'job_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Update status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('shortlisted').last);
    await tester.pumpAndSettle();

    expect(repository.updatedStatus, ApplicationStatus.shortlisted);
  });
}
