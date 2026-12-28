import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/features/jobs/data/repositories/ai_summary_repository_impl.dart';

void main() {
  test('sends job text with Firebase token and parses summary', () async {
    http.Request? captured;
    final repository = AiSummaryRepositoryImpl(
      baseUrl: 'https://api.example.test',
      idTokenProvider: () async => 'firebase-token',
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'summary': {
              'overview': 'Build apps.',
              'keyRequirements': ['Flutter'],
              'skills': ['Dart'],
              'fallback': false,
            },
          }),
          200,
        );
      }),
    );

    final result = await repository.summarize(
      jobId: 'job 1',
      title: 'Engineer',
      description: 'Build apps.',
      requirements: const ['Flutter'],
    );

    expect(captured!.url.path, '/jobs/job%201/summary');
    expect(captured!.headers['authorization'], 'Bearer firebase-token');
    expect(jsonDecode(captured!.body)['job']['title'], 'Engineer');
    expect(result.overview, 'Build apps.');
    expect(result.usedFallback, isFalse);
  });

  test('does not call API without Firebase token', () async {
    var called = false;
    final repository = AiSummaryRepositoryImpl(
      baseUrl: 'https://api.example.test',
      idTokenProvider: () async => null,
      client: MockClient((_) async {
        called = true;
        return http.Response('', 200);
      }),
    );
    await expectLater(
      repository.summarize(
        jobId: 'job',
        title: 'Engineer',
        description: 'Build apps.',
        requirements: const [],
      ),
      throwsA(isA<AiSummaryException>()),
    );
    expect(called, isFalse);
  });

  test('maps server and offline failures to user safe exception', () async {
    final serverFailure = AiSummaryRepositoryImpl(
      baseUrl: 'https://api.example.test',
      idTokenProvider: () async => 'token',
      client: MockClient((_) async => http.Response('', 500)),
    );
    await expectLater(
      serverFailure.summarize(
        jobId: 'job', title: 'Engineer', description: 'Build apps.', requirements: const [],
      ),
      throwsA(isA<AiSummaryException>()),
    );

    final offline = AiSummaryRepositoryImpl(
      baseUrl: 'https://api.example.test',
      idTokenProvider: () async => 'token',
      client: MockClient((_) async => throw Exception('socket unavailable')),
    );
    await expectLater(
      offline.summarize(
        jobId: 'job', title: 'Engineer', description: 'Build apps.', requirements: const [],
      ),
      throwsException,
    );
  });
}
