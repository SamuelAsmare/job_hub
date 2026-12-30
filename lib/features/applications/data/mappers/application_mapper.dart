import '../../domain/models/application.dart';

class ApplicationMapper {
  ApplicationMapper._();

  static Application fromJson(Map<String, dynamic> json) {
    final aiReview = json['aiReview'];
    return Application(
      id: json['id'] as String,
      jobId: json['jobId'] as String,
      jobTitle: json['jobTitle'] as String,
      companyName: json['companyName'] as String,
      applicantId: json['applicantId'] as String,
      employerId: json['employerId'] as String? ?? '',
      messagingEnabled: json['messagingEnabled'] == true,
      cvReference: json['cvReference'] as String,
      cvFileName: json['cvFileName'] as String,
      coverLetter: json['coverLetter'] as String,
      appliedAt: DateTime.parse(json['appliedAt'] as String),
      status: _statusFromString(json['status'] as String?),
      aiReview: aiReview is Map
          ? ApplicationAiReview(
              strengths:
                  List<String>.from(aiReview['strengths'] as List? ?? const []),
              weaknesses: List<String>.from(
                  aiReview['weaknesses'] as List? ?? const []),
              missingInformation: List<String>.from(
                  aiReview['missingInformation'] as List? ?? const []),
              grammarSuggestions: List<String>.from(
                  aiReview['grammarSuggestions'] as List? ?? const []),
              improvementRecommendations: List<String>.from(
                  aiReview['improvementRecommendations'] as List? ?? const []),
            )
          : null,
      employerFeedback: json['employerFeedback'] as String?,
    );
  }

  static ApplicationStatus _statusFromString(String? value) {
    return ApplicationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => ApplicationStatus.pending,
    );
  }

  static Map<String, dynamic> toJson(Application application) {
    return {
      'id': application.id,
      'jobId': application.jobId,
      'jobTitle': application.jobTitle,
      'companyName': application.companyName,
      'applicantId': application.applicantId,
      'employerId': application.employerId,
      'messagingEnabled': application.messagingEnabled,
      'cvReference': application.cvReference,
      'cvFileName': application.cvFileName,
      'coverLetter': application.coverLetter,
      'appliedAt': application.appliedAt.toIso8601String(),
      'status': application.status.name,
      'employerFeedback': application.employerFeedback,
    };
  }
}
