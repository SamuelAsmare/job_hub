import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/core/providers/api_client_provider.dart';
import 'package:job_hub/features/employer/presentation/screens/applicants_screen.dart';

void main() {
  testWidgets(
    'ApplicantsScreen integrates ApplicationRepository and ProfileRemoteDataSource.getSeekerProfileByUserId',
    (tester) async {
      final mockClient = MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.path == '/test/applications/job/job_1') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'job_1_seeker_1',
                  'jobId': 'job_1',
                  'jobTitle': 'Flutter Developer',
                  'companyName': 'Addis Tech',
                  'applicantId': 'seeker_1',
                  'employerId': 'emp_1',
                  'cvReference': 'https://example.com/cv.pdf',
                  'cvFileName': 'abebe_cv.pdf',
                  'coverLetter': 'Excited to apply!',
                  'appliedAt': '2026-12-20T10:00:00.000Z',
                  'status': 'pending',
                },
              ],
            }),
            200,
          );
        }

        if (request.method == 'GET' &&
            request.url.path == '/test/profile/seeker/seeker_1') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'user': {
                  'id': 'seeker_1',
                  'fullName': 'Abebe Kebede',
                  'email': 'abebe@example.com',
                  'role': 'jobSeeker',
                },
                'profile': {
                  'userId': 'seeker_1',
                  'skills': ['Dart', 'Flutter'],
                },
              },
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'NOT_FOUND', 'message': 'Not found'},
          }),
          404,
        );
      });

      final apiClient = ApiClient(
        httpClient: mockClient,
        baseUrl: 'http://localhost:5001/test',
        tokenProvider: () async => 'emp-token',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(apiClient),
          ],
          child: const MaterialApp(
            home: ApplicantsScreen(vacancyId: 'job_1'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Abebe Kebede'), findsOneWidget);
    },
  );
}
