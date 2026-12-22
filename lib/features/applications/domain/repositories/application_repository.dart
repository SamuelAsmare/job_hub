import '../models/application.dart';

abstract interface class ApplicationRepository {
  Future<List<Application>> getApplications();

  Future<Application?> getApplicationById(String id);

  Future<List<Application>> getApplicationsByApplicant(String applicantId);

  Future<List<Application>> getApplicationsByJob(String jobId);

  Future<void> submitApplication(Application application);

  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status, {
    String? employerFeedback,
  });

  Future<bool> hasAlreadyApplied(String jobId, String applicantId);
}
