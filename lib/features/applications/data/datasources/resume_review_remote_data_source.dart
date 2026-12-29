import 'dart:convert';

import '../../../../core/network/api_client.dart';
import '../../domain/models/resume_review_result.dart';

class ResumeReviewRemoteDataSource {
  const ResumeReviewRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<ResumeReviewResult> reviewResume({
    String? resumeText,
    List<int>? documentBytes,
    String? documentType,
    required String jobTitle,
    required String jobDescription,
  }) async {
    final response = await _apiClient.post<ResumeReviewResult>(
      '/applications/resume-review',
      body: {
        if (documentBytes != null)
          'document': {
            'type': documentType,
            'base64': base64Encode(documentBytes),
          }
        else
          'resumeText': resumeText,
        'jobTitle': jobTitle,
        'jobDescription': jobDescription,
        'consent': true,
      },
      decode: (json) {
        if (json is! Map) {
          throw const FormatException(
              'Resume review response must be an object.');
        }
        return ResumeReviewResult.fromJson(
          Map<String, dynamic>.from(json),
        );
      },
    );
    return response.data;
  }
}
