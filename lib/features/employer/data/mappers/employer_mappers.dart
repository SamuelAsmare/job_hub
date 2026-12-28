import '../../../jobs/domain/models/job.dart';
import '../../domain/models/employer_profile.dart';

/// Explicit JSON mappers for [EmployerProfile] and [Job] per `docs/CONTRACT.md` §5 & §10.2.
class EmployerMappers {
  const EmployerMappers._();

  static EmployerProfile employerProfileFromJson(Map<String, dynamic> json) {
    return EmployerProfile(
      employerId: json['employerId'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      industry: json['industry'] as String? ?? '',
      description: json['description'] as String? ?? '',
      location: json['location'] as String?,
      website: json['website'] as String?,
      phone: json['phone'] as String?,
      logoUrl: json['logoUrl'] as String?,
    );
  }

  static Map<String, dynamic> employerProfileToJson(EmployerProfile profile) {
    return {
      'companyName': profile.companyName,
      'industry': profile.industry,
      'description': profile.description,
      'location': profile.location,
      'website': profile.website,
      'phone': profile.phone,
      'logoUrl': profile.logoUrl,
    };
  }

  static Job jobFromJson(Map<String, dynamic> json) {
    final rawRequirements = json['requirements'];
    final requirements = rawRequirements is List
        ? rawRequirements.map((item) => item.toString()).toList()
        : <String>[];

    final rawPostedAt = json['postedAt'] as String?;
    final rawDeadline = json['deadline'] as String?;

    return Job(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      companyLogo: json['companyLogo'] as String?,
      location: json['location'] as String? ?? '',
      description: json['description'] as String? ?? '',
      requirements: requirements,
      experienceLevel: json['experienceLevel'] as String? ?? 'Entry-level',
      workMode: json['workMode'] as String? ?? 'On-site',
      skills: List<String>.from(json['skills'] as List? ?? const []),
      employmentType: json['employmentType'] as String? ?? 'Full-time',
      salary: json['salary'] as String?,
      postedAt: rawPostedAt != null
          ? DateTime.parse(rawPostedAt)
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      deadline: rawDeadline != null ? DateTime.parse(rawDeadline) : null,
      employerId: json['employerId'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  /// Extracts the backend-only `status` field (`"open"` | `"closed"`) per `docs/CONTRACT.md` §10.2.
  static String jobStatusFromJson(Map<String, dynamic> json) {
    final status = json['status'] as String?;
    if (status == 'closed' || status == 'open') {
      return status!;
    }
    return 'open';
  }

  static Map<String, dynamic> jobToCreateJson(Job job) {
    return {
      'title': job.title,
      'companyName': job.companyName,
      if (job.companyLogo != null) 'companyLogo': job.companyLogo,
      'location': job.location,
      'description': job.description,
      'requirements': job.requirements,
      'experienceLevel': job.experienceLevel,
      'workMode': job.workMode,
      'skills': job.skills,
      'employmentType': job.employmentType,
      'salary': job.salary,
      'deadline': job.deadline?.toUtc().toIso8601String(),
      'latitude': job.latitude,
      'longitude': job.longitude,
    };
  }

  static Map<String, dynamic> jobToUpdateJson(
    Job job, {
    String? status,
  }) {
    return {
      'title': job.title,
      'companyName': job.companyName,
      'companyLogo': job.companyLogo,
      'location': job.location,
      'description': job.description,
      'requirements': job.requirements,
      'experienceLevel': job.experienceLevel,
      'workMode': job.workMode,
      'skills': job.skills,
      'employmentType': job.employmentType,
      'salary': job.salary,
      'deadline': job.deadline?.toUtc().toIso8601String(),
      'latitude': job.latitude,
      'longitude': job.longitude,
      if (status != null) 'status': status,
    };
  }
}
