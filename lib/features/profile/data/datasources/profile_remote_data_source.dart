import '../../../../core/network/api_client.dart';
import '../../domain/models/job_seeker_profile.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<JobSeekerProfile?> getProfile() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      'profile/seeker',
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    return JobSeekerProfile(
      userId: response.data['userId'] as String,
      phone: response.data['phone'] as String?,
      bio: response.data['bio'] as String?,
      skills: List<String>.from(response.data['skills'] ?? const []),
      education: List<String>.from(response.data['education'] ?? const []),
      experience: List<String>.from(response.data['experience'] ?? const []),
      cvUrl: response.data['cvUrl'] as String?,
    );
  }

  Future<Map<String, dynamic>> getSeekerProfileByUserId(String userId) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      'profile/seeker/$userId',
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    return response.data;
  }

  Future<void> updateProfile(JobSeekerProfile profile) async {
    await _apiClient.put<Map<String, dynamic>>(
      'profile/seeker',
      body: {
        'phone': profile.phone,
        'bio': profile.bio,
        'skills': profile.skills,
        'education': profile.education,
        'experience': profile.experience,
        'cvUrl': profile.cvUrl,
      },
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  Future<Map<String, dynamic>> getSeekerProfileByUserId(String userId) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      'profile/seeker/${Uri.encodeComponent(userId)}',
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );
    return response.data;
  }
}
