import '../../../../core/errors/api_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/models/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_firebase_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._firebaseDataSource, this._apiClient);

  final AuthFirebaseDataSource _firebaseDataSource;
  final ApiClient _apiClient;

  User _parseUser(Map<String, dynamic> json) {
    final role = switch (json['role']) {
      'jobSeeker' => UserRole.jobSeeker,
      'employer' => UserRole.employer,
      _ => throw const FormatException('Invalid user role from server.'),
    };

    return User(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      role: role,
      profileImage: json['profileImage'] as String?,
    );
  }

  @override
  Future<User?> login(String email, String password) async {
    await _firebaseDataSource.login(
      email: email,
      password: password,
    );

    final response = await _apiClient.get<Map<String, dynamic>>(
      'auth/me',
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    return _parseUser(response.data);
  }

  @override
  Future<User?> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await _firebaseDataSource.register(
      fullName: fullName,
      email: email,
      password: password,
    );

    await _apiClient.post<Map<String, dynamic>>(
      'auth/register',
      body: {
        'fullName': fullName.trim(),
        'role': role.name,
      },
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    await _firebaseDataSource.logout();
    throw const ApiException(
      type: ApiErrorType.forbidden,
      statusCode: 403,
      message:
          'Account created! Please verify your email address from your inbox before signing in.',
    );
  }

  @override
  Future<void> logout() {
    return _firebaseDataSource.logout();
  }

  @override
  Future<User?> getCurrentUser() async {
    if (_firebaseDataSource.currentUser == null) {
      return null;
    }

    if (!(await _firebaseDataSource.isEmailVerified())) {
      await _firebaseDataSource.logout();
      return null;
    }

    final response = await _apiClient.get<Map<String, dynamic>>(
      'auth/me',
      decode: (json) => Map<String, dynamic>.from(json as Map),
    );

    return _parseUser(response.data);
  }
}
