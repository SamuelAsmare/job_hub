import '../../domain/models/application.dart';
import '../../domain/repositories/application_repository.dart';
import '../datasources/application_local_datasource.dart';
import '../datasources/application_remote_datasource.dart';

class ApplicationRepositoryImpl implements ApplicationRepository {
  ApplicationRepositoryImpl(this._dataSource,
      {ApplicationRemoteDataSource? remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  final ApplicationLocalDataSource _dataSource;
  final ApplicationRemoteDataSource? _remoteDataSource;

  @override
  Future<List<Application>> getApplications() {
    if (_remoteDataSource != null) {
      return _remoteDataSource.getMyApplications();
    }
    return _dataSource.getApplications();
  }

  @override
  Future<Application?> getApplicationById(String id) {
    if (_remoteDataSource != null) {
      return _remoteDataSource.getApplicationById(id);
    }
    return _dataSource.getApplicationById(id);
  }

  @override
  Future<List<Application>> getApplicationsByApplicant(String applicantId) {
    if (_remoteDataSource != null) {
      return _remoteDataSource.getMyApplications();
    }
    return _dataSource.getApplicationsByApplicant(applicantId);
  }

  @override
  Future<List<Application>> getApplicationsByJob(String jobId) async {
    if (_remoteDataSource != null) {
      return _remoteDataSource.getApplicationsByJob(jobId);
    }
    return _dataSource.getApplicationsByJob(jobId);
  }

  @override
  Future<bool> hasAlreadyApplied(String jobId, String applicantId) {
    if (_remoteDataSource != null) {
      return _remoteDataSource
          .getMyApplications()
          .then((applications) => applications.any(
                (application) => application.jobId == jobId,
              ));
    }
    return _dataSource.hasAlreadyApplied(jobId, applicantId);
  }

  @override
  Future<void> submitApplication(Application application) async {
    if (_remoteDataSource != null) {
      await _remoteDataSource.submitApplication(application);
      return;
    }
    if (await hasAlreadyApplied(application.jobId, application.applicantId)) {
      throw DuplicateApplicationException(
        jobId: application.jobId,
        applicantId: application.applicantId,
      );
    }
    await _dataSource.addApplication(application);
  }

  @override
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status, {
    String? employerFeedback,
  }) async {
    if (_remoteDataSource != null) {
      return _remoteDataSource.updateApplicationStatus(
        applicationId,
        status,
        employerFeedback: employerFeedback,
      );
    }
    return _dataSource.updateApplicationStatus(
      applicationId,
      status,
      employerFeedback: employerFeedback,
    );
  }
}

class DuplicateApplicationException implements Exception {
  const DuplicateApplicationException({
    required this.jobId,
    required this.applicantId,
  });

  final String jobId;
  final String applicantId;

  @override
  String toString() =>
      'Applicant "$applicantId" has already applied to job "$jobId".';
}
