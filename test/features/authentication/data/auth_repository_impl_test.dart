import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/network/api_client.dart';
import 'package:job_hub/features/authentication/data/datasources/auth_firebase_data_source.dart';
import 'package:job_hub/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:job_hub/features/authentication/domain/models/user.dart';

class _FakeFirebaseUser implements firebase.User {
  _FakeFirebaseUser({this.email = 'user@example.com'});

  @override
  String get uid => 'uid_1';

  @override
  final String? email;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserCredential implements firebase.UserCredential {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthFirebaseDataSource implements AuthFirebaseDataSource {
  firebase.User? fakeCurrentUser;
  Object? loginError;
  Object? registerError;
  Object? logoutError;
  bool logoutCalled = false;
  bool emailVerified = true;

  @override
  Future<bool> isEmailVerified({bool reload = true}) async => emailVerified;

  @override
  firebase.User? get currentUser => fakeCurrentUser;

  @override
  Stream<firebase.User?> get authStateChanges =>
      Stream<firebase.User?>.value(fakeCurrentUser);

  @override
  Future<String?> getIdToken() async => 'fake-id-token';

  @override
  Future<firebase.UserCredential> login({
    required String email,
    required String password,
  }) async {
    if (loginError != null) throw loginError!;
    fakeCurrentUser = _FakeFirebaseUser(email: email);
    return _FakeUserCredential();
  }

  @override
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (registerError != null) throw registerError!;
    fakeCurrentUser = _FakeFirebaseUser(email: email);
  }

  @override
  Future<void> logout() async {
    if (logoutError != null) throw logoutError!;
    logoutCalled = true;
    fakeCurrentUser = null;
  }
}

void main() {
  group('AuthRepositoryImpl', () {
    late _FakeAuthFirebaseDataSource firebaseDataSource;

    ApiClient buildApiClient(MockClientHandler handler) {
      return ApiClient(
        httpClient: MockClient(handler),
        baseUrl: 'http://localhost:5001/test',
        tokenProvider: () async => 'test-token',
      );
    }

    setUp(() {
      firebaseDataSource = _FakeAuthFirebaseDataSource();
    });

    test('login signs in via Firebase and returns user from GET /auth/me',
        () async {
      final apiClient = buildApiClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/test/auth/me');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'uid_1',
              'fullName': 'Abebe Kebede',
              'email': 'abebe@example.com',
              'role': 'jobSeeker',
              'profileImage': null,
            },
          }),
          200,
        );
      });

      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);
      final user = await repo.login('abebe@example.com', 'Password123!');

      expect(user, isNotNull);
      expect(user!.id, 'uid_1');
      expect(user.fullName, 'Abebe Kebede');
      expect(user.role, UserRole.jobSeeker);
    });

    test('register creates Firebase user and posts role to POST /auth/register',
        () async {
      final apiClient = buildApiClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/test/auth/register');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['fullName'], 'Addis Tech');
        expect(body['role'], 'employer');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'emp_1',
              'fullName': 'Addis Tech',
              'email': 'hr@addistech.com',
              'role': 'employer',
            },
          }),
          201,
        );
      });

      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);
      await expectLater(
        () => repo.register(
          fullName: '  Addis Tech  ',
          email: 'hr@addistech.com',
          password: 'Password123!',
          role: UserRole.employer,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.forbidden),
        ),
      );
      expect(firebaseDataSource.logoutCalled, isTrue);
    });

    test('getCurrentUser signs out and returns null when email is unverified',
        () async {
      firebaseDataSource.fakeCurrentUser = _FakeFirebaseUser();
      firebaseDataSource.emailVerified = false;
      var apiCalled = false;
      final apiClient = buildApiClient((request) async {
        apiCalled = true;
        return http.Response('{}', 200);
      });

      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);
      final user = await repo.getCurrentUser();

      expect(user, isNull);
      expect(firebaseDataSource.logoutCalled, isTrue);
      expect(apiCalled, isFalse);
    });

    test('getCurrentUser returns null without calling API when signed out',
        () async {
      var apiCalled = false;
      final apiClient = buildApiClient((request) async {
        apiCalled = true;
        return http.Response('{}', 200);
      });

      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);
      final user = await repo.getCurrentUser();

      expect(user, isNull);
      expect(apiCalled, isFalse);
    });

    test('getCurrentUser fetches profile when Firebase user is present',
        () async {
      firebaseDataSource.fakeCurrentUser = _FakeFirebaseUser();
      final apiClient = buildApiClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'uid_1',
              'fullName': 'Abebe Kebede',
              'email': 'abebe@example.com',
              'role': 'jobSeeker',
            },
          }),
          200,
        );
      });

      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);
      final user = await repo.getCurrentUser();

      expect(user?.id, 'uid_1');
    });

    test('logout delegates to Firebase data source', () async {
      final apiClient = buildApiClient((_) async => http.Response('{}', 200));
      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);

      await repo.logout();
      expect(firebaseDataSource.logoutCalled, isTrue);
    });

    test('login failure path: rethrows FirebaseAuthException on bad password',
        () async {
      firebaseDataSource.loginError = firebase.FirebaseAuthException(
        code: 'wrong-password',
        message: 'Invalid password',
      );
      final apiClient = buildApiClient((_) async => http.Response('{}', 200));
      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);

      await expectLater(
        () => repo.login('abebe@example.com', 'wrong'),
        throwsA(isA<firebase.FirebaseAuthException>()),
      );
    });

    test('login failure path: throws ApiException when /auth/me fails',
        () async {
      final apiClient = buildApiClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'UNAUTHORIZED', 'message': 'Invalid token'},
          }),
          401,
        );
      });
      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);

      await expectLater(
        () => repo.login('abebe@example.com', 'Password123!'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.unauthorized),
        ),
      );
    });

    test('login failure path: throws FormatException on unsupported server role',
        () async {
      final apiClient = buildApiClient((_) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'uid_1',
              'fullName': 'Abebe Kebede',
              'email': 'abebe@example.com',
              'role': 'admin',
            },
          }),
          200,
        );
      });
      final repo = AuthRepositoryImpl(firebaseDataSource, apiClient);

      await expectLater(
        () => repo.login('abebe@example.com', 'Password123!'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
