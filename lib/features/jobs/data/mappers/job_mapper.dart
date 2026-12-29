import '../../domain/models/job.dart';

class JobMapper {
  JobMapper._();

  static Job fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id'] as String,
      title: json['title'] as String,
      companyName: json['companyName'] as String,
      companyLogo: json['companyLogo'] as String?,
      location: json['location'] as String,
      description: json['description'] as String,
      requirements: (json['requirements'] as List<dynamic>? ?? [])
          .map((item) => item as String)
          .toList(),
      experienceLevel: json['experienceLevel'] as String? ?? 'Entry-level',
      workMode: json['workMode'] as String? ?? 'On-site',
      skills: List<String>.from(json['skills'] as List? ?? const []),
      employmentType: json['employmentType'] as String,
      salary: json['salary'] as String?,
      postedAt: DateTime.parse(json['postedAt'] as String),
      deadline: json['deadline'] == null
          ? null
          : DateTime.parse(json['deadline'] as String),
      employerId: json['employerId'] as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  static Map<String, dynamic> toJson(Job job) {
    return {
      'id': job.id,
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
      'postedAt': job.postedAt.toIso8601String(),
      'deadline': job.deadline?.toIso8601String(),
      'employerId': job.employerId,
      'latitude': job.latitude,
      'longitude': job.longitude,
    };
  }
}
