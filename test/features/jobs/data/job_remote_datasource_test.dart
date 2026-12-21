import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/features/jobs/data/datasources/job_remote_datasource.dart';

void main() {
  group('JobRemoteDataSource', () {
    late JobRemoteDataSource dataSource;

    final jobJson = {
      'id': 'job_001',
      'title': 'Senior Flutter Developer',
      'companyName': 'TechCorp Solutions',
      'companyLogo': null,
      'location': 'Addis Ababa',
      'description': 'Develop Flutter applications.',
      'requirements': ['Flutter', 'Dart'],
      'employmentType': 'Full-time',
      'salary': 'Negotiable',
      'postedAt': '2026-12-20T10:00:00.000Z',
      'deadline': null,
      'employerId': 'emp_001',
      'latitude': 8.995,
      'longitude': 38.787,
    };

    setUp(() {
      final client = MockClient((request) async {
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers.containsKey('Authorization'), isFalse);

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [jobJson],
            'meta': {
              'page': 1,
              'limit': 20,
              'total': 1,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      dataSource = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );
    });

    test('fetches and decodes jobs from the API', () async {
      final jobs = await dataSource.getJobs();

      expect(jobs, hasLength(1));
      expect(jobs.first.id, 'job_001');
      expect(jobs.first.title, 'Senior Flutter Developer');
      expect(jobs.first.companyName, 'TechCorp Solutions');
      expect(jobs.first.requirements, ['Flutter', 'Dart']);
      expect(jobs.first.latitude, 8.995);
      expect(jobs.first.longitude, 38.787);
    });

    test('fetches a job by ID', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/jobs/job_001');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': jobJson,
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      final job = await remote.getJobById('job_001');

      expect(job, isNotNull);
      expect(job!.id, 'job_001');
    });

    test('returns null when a job does not exist', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {
              'code': 'NOT_FOUND',
              'message': 'Job not found',
            },
          }),
          404,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      expect(await remote.getJobById('missing'), isNull);
    });

    test('sends search query using q parameter', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['q'], 'Flutter');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [jobJson],
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      final jobs = await remote.searchJobs('Flutter');

      expect(jobs, hasLength(1));
    });

    test('sends nearby search coordinates and radius', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['lat'], '8.995');
        expect(request.url.queryParameters['lng'], '38.787');
        expect(request.url.queryParameters['radiusKm'], '10.0');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [jobJson],
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      final jobs = await remote.getNearbyJobs(
        latitude: 8.995,
        longitude: 38.787,
        radiusInKm: 10,
      );

      expect(jobs, hasLength(1));
    });

    test('decodes an empty jobs list', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [],
            'meta': {
              'page': 1,
              'limit': 20,
              'total': 0,
            },
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      expect(await remote.searchJobs('No matches'), isEmpty);
    });

    test('supports the legacy jobs wrapper in decoded data', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'jobs': [jobJson],
            },
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      expect(await remote.searchJobs('Flutter'), hasLength(1));
    });

    test('rejects malformed response data', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'unexpected': true},
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      expect(
        () => remote.searchJobs('Flutter'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.type,
            'type',
            ApiErrorType.unknown,
          ),
        ),
      );
    });

    test('preserves pagination metadata and requests the next page', () async {
      final requestedPages = <String?>[];
      final client = MockClient((request) async {
        final page = request.url.queryParameters['page'];
        requestedPages.add(page);

        if (page == '1') {
          final firstPage = List.generate(
            20,
            (index) => {
              ...jobJson,
              'id': 'job_$index',
              'title': 'Job $index',
            },
          );

          return http.Response(
            jsonEncode({
              'success': true,
              'data': firstPage,
              'meta': {
                'page': 1,
                'limit': 20,
                'total': 21,
              },
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                ...jobJson,
                'id': 'job_20',
                'title': 'Job 20',
              },
            ],
            'meta': {
              'page': 2,
              'limit': 20,
              'total': 21,
            },
          }),
          200,
        );
      });

      final remote = JobRemoteDataSource(
        ApiClient(
          httpClient: client,
          baseUrl: 'https://example.com/api',
        ),
      );

      final jobs = await remote.getJobs();

      expect(requestedPages, ['1', '2']);
      expect(jobs, hasLength(21));
      expect(jobs.last.id, 'job_20');
    });

    test('search and nearby requests preserve filters across pages', () async {
      final cases = [
        (
          invoke: (JobRemoteDataSource remote) => remote.searchJobs('Flutter'),
          filter: 'q',
          value: 'Flutter',
        ),
        (
          invoke: (JobRemoteDataSource remote) => remote.getNearbyJobs(
                latitude: 8.995,
                longitude: 38.787,
                radiusInKm: 10,
              ),
          filter: 'lat',
          value: '8.995',
        ),
      ];

      for (final testCase in cases) {
        final requestedPages = <String?>[];
        final client = MockClient((request) async {
          expect(request.url.queryParameters[testCase.filter], testCase.value);
          final page = request.url.queryParameters['page'];
          requestedPages.add(page);
          final pageJobs = page == '1'
              ? List.generate(
                  20,
                  (index) => {
                    ...jobJson,
                    'id': 'job_$index',
                  },
                )
              : [
                  {
                    ...jobJson,
                    'id': 'job_20',
                  },
                ];

          return http.Response(
            jsonEncode({
              'success': true,
              'data': pageJobs,
              'meta': {
                'page': int.parse(page!),
                'limit': 20,
                'total': 21,
              },
            }),
            200,
          );
        });
        final remote = JobRemoteDataSource(
          ApiClient(
            httpClient: client,
            baseUrl: 'https://example.com/api',
          ),
        );

        final jobs = await testCase.invoke(remote);

        expect(requestedPages, ['1', '2']);
        expect(jobs, hasLength(21));
      }
    });
  });
}
