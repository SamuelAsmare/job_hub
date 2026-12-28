import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:job_hub/features/profile/data/repositories/job_seeker_profile_repository_impl.dart';
import 'package:job_hub/features/profile/domain/models/job_seeker_profile.dart';

void main() {
  group('JobSeekerProfileRepositoryImpl', () {
    ApiClient buildApiClient(MockClientHandler handler) {
      return ApiClient(
        httpClient: MockClient(handler),
        baseUrl: 'http://localhost:5001/test',
        tokenProvider: () async => 'test-token',
      );
    }

    test('getProfile returns mapped JobSeekerProfile from GET /profile/seeker',
        () async {
      final apiClient = buildApiClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/test/profile/seeker');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'userId': 'seeker_1',
              'phone': '+251911000000',
              'bio': 'Flutter developer',
              'skills': ['Dart', 'Flutter'],
              'education': ['BSc Computer Science'],
              'experience': ['2 years mobile dev'],
              'cvUrl': 'https://example.com/cv.pdf',
            },
          }),
          200,
        );
      });

      final repo = JobSeekerProfileRepositoryImpl(
        ProfileRemoteDataSource(apiClient),
      );
      final profile = await repo.getProfile('seeker_1');

      expect(profile, isNotNull);
      expect(profile!.userId, 'seeker_1');
      expect(profile.skills, ['Dart', 'Flutter']);
      expect(profile.cvUrl, 'https://example.com/cv.pdf');
    });

    test('updateProfile sends expected payload to PUT /profile/seeker',
        () async {
      final apiClient = buildApiClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/test/profile/seeker');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['bio'], 'Updated bio');
        expect(body['skills'], ['Dart', 'Riverpod']);
        return http.Response(
          jsonEncode({'success': true, 'data': body}),
          200,
        );
      });

      final repo = JobSeekerProfileRepositoryImpl(
        ProfileRemoteDataSource(apiClient),
      );
      await repo.updateProfile(
        const JobSeekerProfile(
          userId: 'seeker_1',
          phone: '+251911000000',
          bio: 'Updated bio',
          skills: ['Dart', 'Riverpod'],
        ),
      );
    });

    test('getProfile failure path: throws ApiException on 404/500 error',
        () async {
      final apiClient = buildApiClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'NOT_FOUND', 'message': 'Profile not found'},
          }),
          404,
        );
      });

      final repo = JobSeekerProfileRepositoryImpl(
        ProfileRemoteDataSource(apiClient),
      );

      await expectLater(
        () => repo.getProfile('missing_user'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.notFound),
        ),
      );
    });

    test('updateProfile failure path: throws ApiException on 422 validation error',
        () async {
      final apiClient = buildApiClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'VALIDATION_ERROR', 'message': 'Invalid phone'},
          }),
          422,
        );
      });

      final repo = JobSeekerProfileRepositoryImpl(
        ProfileRemoteDataSource(apiClient),
      );

      await expectLater(
        () => repo.updateProfile(
          const JobSeekerProfile(userId: 'seeker_1', phone: 'bad'),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.validation),
        ),
      );
    });
  });
}
