import '../../../../core/network/api_client.dart';
import '../../../../core/errors/api_exception.dart';
import '../../domain/models/job.dart';
import '../mappers/job_mapper.dart';

class JobRemoteDataSource {
  JobRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Job>> getJobs() async {
    return _getJobs();
  }

  Future<List<Job>> _getJobs({
    Map<String, String> filters = const {},
  }) async {
    const pageSize = 20;
    var page = 1;
    final jobs = <Job>[];

    while (true) {
      final response = await _apiClient.get<List<Job>>(
        'jobs',
        requiresAuth: false,
        queryParameters: {
          ...filters,
          'page': '$page',
          'limit': '$pageSize',
        },
        decode: _decodeJobList,
      );

      jobs.addAll(response.data);

      final total = response.meta?['total'];
      if (response.data.isEmpty ||
          (total is num && jobs.length >= total) ||
          (total is! num && response.data.length < pageSize)) {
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
    return _getJobs(filters: {'q': query});
  }

  Future<List<Job>> getJobsByLocation(String location) {
    return _getJobs(filters: {'location': location});
  }

  Future<List<Job>> getNearbyJobs({
    required double latitude,
    required double longitude,
    required double radiusInKm,
  }) async {
    return _getJobs(
      filters: {
        'lat': '$latitude',
        'lng': '$longitude',
        'radiusKm': '$radiusInKm',
      },
    );
  }

  List<Job> _decodeJobList(Object? json) {
    final List<dynamic> rawJobs;

    if (json is List) {
      rawJobs = json;
    } else if (json is Map) {
      final data = Map<String, dynamic>.from(json);
      if (data['jobs'] is List) {
        rawJobs = data['jobs'] as List<dynamic>;
      } else {
        throw const FormatException('Jobs response data is not a list.');
      }
    } else {
      throw const FormatException('Jobs response data is not a list.');
    }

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
