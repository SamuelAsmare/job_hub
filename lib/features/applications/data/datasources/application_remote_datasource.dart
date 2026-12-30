import '../../../../core/errors/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/models/application.dart';
import '../mappers/application_mapper.dart';

class ApplicationRemoteDataSource {
  ApplicationRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Application>> getMyApplications() async {
    final response = await _apiClient.get<List<Application>>(
      'applications/me',
      decode: _decodeApplicationList,
    );
    return response.data;
  }

  Future<Application?> getApplicationById(String applicationId) async {
    try {
      final response = await _apiClient.get<Application>(
        'applications/${Uri.encodeComponent(applicationId)}',
        decode: (json) => ApplicationMapper.fromJson(
          Map<String, dynamic>.from(json as Map),
        ),
      );
      return response.data;
    } on ApiException catch (error) {
      if (error.type == ApiErrorType.notFound) return null;
      rethrow;
    }
  }

  Future<List<int>> downloadCv(String applicationId) {
    return _apiClient.getBytes(
      'applications/${Uri.encodeComponent(applicationId)}/cv',
    );
  }

  Future<List<Application>> getApplicationsByJob(String jobId) async {
    final response = await _apiClient.get<List<Application>>(
      'applications/job/${Uri.encodeComponent(jobId)}',
      decode: _decodeApplicationList,
    );
    return response.data;
  }

  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status, {
    String? employerFeedback,
  }) async {
    final response = await _apiClient.patch<Application>(
      'applications/${Uri.encodeComponent(applicationId)}/status',
      body: {
        'status': status.name,
        if (employerFeedback != null) 'employerFeedback': employerFeedback,
      },
      decode: (json) => ApplicationMapper.fromJson(
        Map<String, dynamic>.from(json as Map),
      ),
    );
    return response.data;
  }

  Future<Application> submitApplication(Application application) async {
    final response = await _apiClient.post<Application>(
      'applications',
      body: {
        'jobId': application.jobId,
        'cvReference': application.cvReference,
        'cvFileName': application.cvFileName,
        'coverLetter': application.coverLetter,
      },
      decode: (json) => ApplicationMapper.fromJson(
        Map<String, dynamic>.from(json as Map),
      ),
    );
    return response.data;
  }

  List<Application> _decodeApplicationList(Object? json) {
    if (json is! List) {
      throw const FormatException('Applications response data is not a list.');
    }
    return json
        .map((item) =>
            ApplicationMapper.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
