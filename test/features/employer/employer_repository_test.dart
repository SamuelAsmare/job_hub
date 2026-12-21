import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/features/employer/data/mappers/employer_mappers.dart';
import 'package:job_hub/features/employer/data/repositories/employer_repository_impl.dart';
import 'package:job_hub/features/employer/domain/models/employer_profile.dart';
import 'package:job_hub/features/jobs/domain/models/job.dart';

void main() {
  group('EmployerMappers', () {
    test('maps EmployerProfile to/from JSON', () {
      final json = {
        'employerId': 'emp_1',
        'companyName': 'Addis Tech',
        'industry': 'Software',
        'description': 'Cloud & mobile',
        'location': 'Addis Ababa',
        'website': 'https://addistech.et',
        'phone': '+251911000000',
        'logoUrl': 'https://addistech.et/logo.png',
      };

      final profile = EmployerMappers.employerProfileFromJson(json);
      expect(profile.employerId, 'emp_1');
      expect(profile.companyName, 'Addis Tech');
      expect(profile.logoUrl, 'https://addistech.et/logo.png');

      final serialized = EmployerMappers.employerProfileToJson(profile);
      expect(serialized['companyName'], 'Addis Tech');
      expect(serialized['industry'], 'Software');
      expect(serialized.containsKey('employerId'), isFalse);
    });

    test('maps Job and extracts status per CONTRACT.md §10.2', () {
      final json = {
        'id': 'job_1',
        'title': 'Flutter Dev',
        'companyName': 'Addis Tech',
        'companyLogo': null,
        'location': 'Addis Ababa',
        'description': 'Build mobile apps',
        'requirements': ['Dart', 'Flutter'],
        'employmentType': 'Full-time',
        'salary': '40,000 ETB',
        'postedAt': '2026-12-20T12:00:00.000Z',
        'deadline': '2027-01-15T00:00:00.000Z',
        'employerId': 'emp_1',
        'latitude': 9.03,
        'longitude': 38.74,
        'status': 'closed',
      };

      final job = EmployerMappers.jobFromJson(json);
      expect(job.id, 'job_1');
      expect(job.requirements, ['Dart', 'Flutter']);
      expect(job.postedAt.toUtc().year, 2026);
      expect(job.deadline?.toUtc().year, 2027);
      expect(EmployerMappers.jobStatusFromJson(json), 'closed');
      expect(EmployerMappers.jobStatusFromJson({'status': null}), 'open');

      final updateJson = EmployerMappers.jobToUpdateJson(job, status: 'closed');
      expect(updateJson['status'], 'closed');
      expect(updateJson['title'], 'Flutter Dev');
    });
  });

  group('EmployerRepositoryImpl', () {
    ApiClient createClient(
      Future<http.Response> Function(http.Request request) handler,
    ) {
      return ApiClient(
        httpClient: MockClient(handler),
        baseUrl: 'http://localhost:5001/test',
        tokenProvider: () async => 'fake-token',
      );
    }

    test('getEmployerProfile returns profile on 200 and null on 404', () async {
      final repo200 = EmployerRepositoryImpl(
        createClient((req) async {
          expect(req.url.path, '/test/employer/profile');
          expect(req.headers['Authorization'], 'Bearer fake-token');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'employerId': 'emp_1',
                'companyName': 'Addis Tech',
                'industry': 'Software',
                'description': 'Tech co',
              },
            }),
            200,
          );
        }),
      );

      final profile = await repo200.getEmployerProfile('emp_1');
      expect(profile, isNotNull);
      expect(profile!.companyName, 'Addis Tech');

      final repo404 = EmployerRepositoryImpl(
        createClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'error': {'code': 'NOT_FOUND', 'message': 'Not found'},
            }),
            404,
          );
        }),
      );

      expect(await repo404.getEmployerProfile('emp_1'), isNull);
    });

    test('saveEmployerProfile sends PUT /employer/profile and maps 422', () async {
      final repo = EmployerRepositoryImpl(
        createClient((req) async {
          expect(req.method, 'PUT');
          expect(req.url.path, '/test/employer/profile');
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['companyName'], 'Addis Tech');
          return http.Response(
            jsonEncode({'success': true, 'data': body}),
            200,
          );
        }),
      );

      await repo.saveEmployerProfile(
        const EmployerProfile(
          employerId: 'emp_1',
          companyName: 'Addis Tech',
          industry: 'Software',
          description: 'Tech co',
        ),
      );

      final invalidRepo = EmployerRepositoryImpl(
        createClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'error': {
                'code': 'VALIDATION_ERROR',
                'message': 'Invalid profile',
              },
            }),
            422,
          );
        }),
      );

      await expectLater(
        invalidRepo.saveEmployerProfile(
          const EmployerProfile(
            employerId: 'emp_1',
            companyName: '',
            industry: 'Software',
            description: 'Tech co',
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.validation),
        ),
      );
    });

    test('getVacancies, createVacancy, updateVacancy, deleteVacancy work over REST', () async {
      final sampleJobJson = {
        'id': 'job_1',
        'title': 'Backend Engineer',
        'companyName': 'Addis Tech',
        'location': 'Addis Ababa',
        'description': 'Node.js APIs',
        'requirements': ['Node.js'],
        'employmentType': 'Full-time',
        'postedAt': '2026-12-20T12:00:00.000Z',
        'employerId': 'emp_1',
        'status': 'open',
      };

      final repo = EmployerRepositoryImpl(
        createClient((req) async {
          if (req.method == 'GET' && req.url.path == '/test/employer/vacancies') {
            return http.Response(
              jsonEncode({'success': true, 'data': [sampleJobJson]}),
              200,
            );
          }
          if (req.method == 'POST' && req.url.path == '/test/employer/vacancies') {
            return http.Response(
              jsonEncode({'success': true, 'data': sampleJobJson}),
              201,
            );
          }
          if (req.method == 'PUT' && req.url.path == '/test/employer/vacancies/job_1') {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['status'], 'closed');
            return http.Response(
              jsonEncode({'success': true, 'data': sampleJobJson}),
              200,
            );
          }
          if (req.method == 'DELETE' && req.url.path == '/test/employer/vacancies/job_1') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'deleted': true, 'id': 'job_1'},
              }),
              200,
            );
          }
          return http.Response('Not found', 404);
        }),
      );

      final list = await repo.getVacancies('emp_1');
      expect(list, hasLength(1));
      expect(list.first.title, 'Backend Engineer');

      final created = await repo.createVacancy(
        Job(
          id: '',
          title: 'Backend Engineer',
          companyName: 'Addis Tech',
          location: 'Addis Ababa',
          description: 'Node.js APIs',
          requirements: const ['Node.js'],
          employmentType: 'Full-time',
          postedAt: DateTime.utc(2026, 12, 20),
          employerId: 'emp_1',
        ),
      );
      expect(created.id, 'job_1');

      await repo.updateVacancy(created, status: 'closed');
      await repo.deleteVacancy(employerId: 'emp_1', vacancyId: 'job_1');
    });

    test('maps 403 error to ApiErrorType.forbidden', () async {
      final repo = EmployerRepositoryImpl(
        createClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'error': {'code': 'FORBIDDEN', 'message': 'Not owner'},
            }),
            403,
          );
        }),
      );

      await expectLater(
        repo.getVacancyById(employerId: 'emp_1', vacancyId: 'job_other'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.forbidden),
        ),
      );
    });
  });
}
