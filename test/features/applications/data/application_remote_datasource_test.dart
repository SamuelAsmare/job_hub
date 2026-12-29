import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/features/applications/data/datasources/application_remote_datasource.dart';
import 'package:job_hub/features/applications/data/datasources/application_local_datasource.dart';
import 'package:job_hub/features/applications/data/repositories/application_repository_impl.dart';
import 'package:job_hub/features/applications/domain/models/application.dart';

void main() {
  Map<String, dynamic> applicationJson({
    String status = 'pending',
  }) =>
      {
        'id': 'job_1_seeker_1',
        'jobId': 'job_1',
        'jobTitle': 'Flutter Developer',
        'companyName': 'Acme',
        'applicantId': 'seeker_1',
        'employerId': 'emp_1',
        'cvReference': 'resume.pdf',
        'cvFileName': 'resume.pdf',
        'coverLetter': 'Hello',
        'appliedAt': '2026-12-20T10:00:00.000Z',
        'status': status,
        'employerFeedback': null,
      };

  test('maps applications and employerId from job applicant API', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/applications/job/job_1');
      expect(request.headers['Authorization'], 'Bearer test-token');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [applicationJson()],
        }),
        200,
      );
    });
    final dataSource = ApplicationRemoteDataSource(
      ApiClient(
        httpClient: client,
        tokenProvider: () async => 'test-token',
        baseUrl: 'https://example.com/api',
      ),
    );

    final applications = await dataSource.getApplicationsByJob('job_1');

    expect(applications, hasLength(1));
    expect(applications.first.employerId, 'emp_1');
    expect(applications.first.applicantId, 'seeker_1');
  });

  test('loads the signed-in user applications from the backend', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/applications/me');
      expect(request.headers['Authorization'], 'Bearer test-token');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [applicationJson()],
        }),
        200,
      );
    });
    final remoteDataSource = ApplicationRemoteDataSource(
      ApiClient(
        httpClient: client,
        tokenProvider: () async => 'test-token',
        baseUrl: 'https://example.com/api',
      ),
    );
    final repository = ApplicationRepositoryImpl(
      ApplicationLocalDataSource(initialApplications: const []),
      remoteDataSource: remoteDataSource,
    );

    final applications =
        await repository.getApplicationsByApplicant('seeker_1');

    expect(applications, hasLength(1));
    expect(applications.single.id, 'job_1_seeker_1');
  });

  test('loads an application by ID from the backend', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/applications/job_1_seeker_1');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': applicationJson(),
        }),
        200,
      );
    });
    final dataSource = ApplicationRemoteDataSource(
      ApiClient(
        httpClient: client,
        tokenProvider: () async => 'test-token',
        baseUrl: 'https://example.com/api',
      ),
    );

    final application = await dataSource.getApplicationById('job_1_seeker_1');

    expect(application?.id, 'job_1_seeker_1');
  });

  test('submits and maps a new application', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/applications');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['jobId'], 'job_1');
      return http.Response(
        jsonEncode({'success': true, 'data': applicationJson()}),
        201,
      );
    });
    final dataSource = ApplicationRemoteDataSource(
      ApiClient(
        httpClient: client,
        tokenProvider: () async => 'test-token',
        baseUrl: 'https://example.com/api',
      ),
    );

    final application = await dataSource.submitApplication(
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
      ),
    );

    expect(application.employerId, 'emp_1');
  });

  test('PATCHes application status and optional feedback', () async {
    final client = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(
        request.url.path,
        '/api/applications/job_1_seeker_1/status',
      );
      expect(
        jsonDecode(request.body),
        {'status': 'shortlisted', 'employerFeedback': 'Strong candidate'},
      );
      return http.Response(
        jsonEncode({
          'success': true,
          'data': applicationJson(status: 'shortlisted'),
        }),
        200,
      );
    });
    final dataSource = ApplicationRemoteDataSource(
      ApiClient(
        httpClient: client,
        tokenProvider: () async => 'test-token',
        baseUrl: 'https://example.com/api',
      ),
    );

    final updated = await dataSource.updateApplicationStatus(
      'job_1_seeker_1',
      ApplicationStatus.shortlisted,
      employerFeedback: 'Strong candidate',
    );

    expect(updated.status, ApplicationStatus.shortlisted);
  });
}
