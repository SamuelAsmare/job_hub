import '../../../../core/network/api_client.dart';
import '../../../../core/errors/api_exception.dart';
import '../../domain/models/job.dart';
import '../mappers/job_mapper.dart';

class JobRemoteDataSource {
  JobRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Job>> getJobs() async {
    const pageSize = 20;
    var page = 1;
    final jobs = <Job>[];

    while (true) {
      final response = await _apiClient.get<List<Job>>(
        'jobs',
        requiresAuth: false,
        queryParameters: {
          'page': '$page',
          'limit': '$pageSize',
        },
        decode: _decodeJobList,
      );

      jobs.addAll(response.data);

      final total = response.meta?['total'];
      if (total is! num || jobs.length >= total || response.data.isEmpty) {
        break;
      }

      page++;
    }

    return jobs;
  }

  Future<Job?> getJobById(String jobId) async {
    try {
      final response = await _apiClient.get<Job>(
        'jobs/${Uri.encodeComponent(jobId)}',
        requiresAuth: false,
        decode: (json) => JobMapper.fromJson(
          Map<String, dynamic>.from(json as Map),
        ),
      );

      return response.data;
    } catch (error) {
      if (error is ApiException && error.type == ApiErrorType.notFound) {
        return null;
      }
      rethrow;
    }
  }

  Future<List<Job>> searchJobs(String query) async {
    final response = await _apiClient.get<List<Job>>(
      'jobs',
      requiresAuth: false,
      queryParameters: {'q': query},
      decode: _decodeJobList,
    );

    return response.data;
  }

  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async {
    final response = await _apiClient.get<List<Job>>(
      'jobs',
      requiresAuth: false,
      queryParameters: {
        'lat': '$latitude',
        'lng': '$longitude',
        'radiusKm': '$radiusInKm',
      },
      decode: _decodeJobList,
    );

    return response.data;
  }

  List<Job> _decodeJobList(Object? json) {
    final data = Map<String, dynamic>.from(json as Map);
    final rawJobs = data['jobs'] as List<dynamic>;

    return rawJobs
        .map(
          (item) => JobMapper.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  void close() => _apiClient.close();
}
