import '../../../../core/errors/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../jobs/domain/models/job.dart';
import '../../domain/models/employer_profile.dart';
import '../../domain/repositories/employer_repository.dart';
import '../mappers/employer_mappers.dart';

class EmployerRepositoryImpl implements EmployerRepository {
  EmployerRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  // --------------------------------------------------
  // Employer Profile
  // --------------------------------------------------

  @override
  Future<EmployerProfile?> getEmployerProfile(String employerId) async {
    try {
      final response = await _apiClient.get<dynamic>('/employer/profile');
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return EmployerMappers.employerProfileFromJson(data);
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<void> saveEmployerProfile(EmployerProfile profile) async {
    await _apiClient.put<dynamic>(
      '/employer/profile',
      body: EmployerMappers.employerProfileToJson(profile),
    );
  }

  // --------------------------------------------------
  // Vacancy Management
  // --------------------------------------------------

  @override
  Future<List<Job>> getVacancies(String employerId) async {
    final response = await _apiClient.get<dynamic>('/employer/vacancies');
    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(EmployerMappers.jobFromJson)
        .toList();
  }

  @override
  Future<Job?> getVacancyById({
    required String employerId,
    required String vacancyId,
  }) async {
    try {
      final response =
          await _apiClient.get<dynamic>('/employer/vacancies/$vacancyId');
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return EmployerMappers.jobFromJson(data);
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<Job> createVacancy(Job vacancy) async {
    final response = await _apiClient.post<dynamic>(
      '/employer/vacancies',
      body: EmployerMappers.jobToCreateJson(vacancy),
    );
    return EmployerMappers.jobFromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> updateVacancy(Job vacancy, {String? status}) async {
    await _apiClient.put<dynamic>(
      '/employer/vacancies/${vacancy.id}',
      body: EmployerMappers.jobToUpdateJson(vacancy, status: status),
    );
  }

  @override
  Future<void> deleteVacancy({
    required String employerId,
    required String vacancyId,
  }) async {
    await _apiClient.delete<dynamic>('/employer/vacancies/$vacancyId');
  }
}
