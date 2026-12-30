import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/app_constants.dart';
import '../../domain/models/ai_job_summary.dart';
import '../../domain/repositories/ai_summary_repository.dart';

typedef IdTokenProvider = Future<String?> Function();

class AiSummaryRepositoryImpl implements AiSummaryRepository {
  AiSummaryRepositoryImpl({
    required this.baseUrl,
    required this.idTokenProvider,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final IdTokenProvider idTokenProvider;
  final http.Client _client;

  @override
  Future<AiJobSummary> summarize({
    required String jobId,
    required String title,
    required String description,
    required List<String> requirements,
  }) async {
    final token = await idTokenProvider();
    if (token == null || token.isEmpty) {
      throw const AiSummaryException(
        'Sign in with a Firebase account to request an AI summary.',
      );
    }
    final normalizedBaseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(
              '$normalizedBaseUrl/jobs/${Uri.encodeComponent(jobId)}/summary',
            ),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'job': {
                'title': title,
                'description': description,
                'requirements': requirements,
              },
            }),
          )
          .timeout(const Duration(seconds: AppConstants.networkTimeoutSeconds));
    } on TimeoutException {
      throw const AiSummaryException(
        'The AI summary request timed out. Try again.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiSummaryException(
        response.statusCode == 404
            ? 'This job is no longer available for a summary.'
            : 'The AI summary service is unavailable. Try again.',
      );
    }
    try {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      return AiJobSummary.fromJson(payload['summary'] as Map<String, dynamic>);
    } on FormatException {
      throw const AiSummaryException('The summary response was invalid. Try again.');
    } on TypeError {
      throw const AiSummaryException('The summary response was invalid. Try again.');
    }
  }
}

class AiSummaryException implements Exception {
  const AiSummaryException(this.message);
  final String message;
  @override
  String toString() => message;
}
