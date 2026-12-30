import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app;
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/domain/repositories/auth_repository.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';

class FakeAuthRepository implements AuthRepository {
  User? user;
  bool shouldFail = false;
  Object? failure;
  bool loggedOut = false;

  @override
  Future<User?> login(String email, String password) async {
    if (failure != null) throw failure!;
    if (shouldFail) throw Exception('Login failed');
    return user;
  }

  @override
  Future<User?> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (failure != null) throw failure!;
    if (shouldFail) throw Exception('Registration failed');
    return user;
  }

  @override
  Future<void> logout() async {
    if (shouldFail) throw Exception('Logout failed');
    loggedOut = true;
  }

  @override
  Future<User?> getCurrentUser() async => user;
}

class _InvalidIdentityRepository implements AuthRepository {
  final invalidUser = const User(
    id: '  ',
    fullName: 'Invalid user',
    email: 'invalid@example.com',
    role: UserRole.jobSeeker,
  );

  @override
  Future<User?> login(String email, String password) async => invalidUser;

  @override
  Future<User?> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async =>
      invalidUser;

  @override
  Future<void> logout() async {}

  @override
  Future<User?> getCurrentUser() async => invalidUser;
}

void main() {
  late ProviderContainer container;
  late FakeAuthRepository repository;

  const testUser = User(
    id: 'firebase-uid-123',
    fullName: 'Abebe Kebede',
    email: 'abebe@example.com',
    role: UserRole.jobSeeker,
  );

  setUp(() {
    repository = FakeAuthRepository()..user = testUser;

    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('AuthController', () {
    test('rejects authenticated users with blank IDs', () async {
      final invalidContainer = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _InvalidIdentityRepository(),
          ),
        ],
      );
      addTearDown(invalidContainer.dispose);

      final loginSucceeded = await invalidContainer
          .read(authProvider.notifier)
          .login(email: 'invalid@example.com', password: 'password123');
      expect(loginSucceeded, isFalse);
      expect(invalidContainer.read(authProvider).isAuthenticated, isFalse);
      expect(invalidContainer.read(authProvider).user, isNull);

      final registrationSucceeded =
          await invalidContainer.read(authProvider.notifier).register(
                fullName: 'Invalid user',
                email: 'invalid@example.com',
                password: 'password123',
                role: UserRole.jobSeeker,
              );
      expect(registrationSucceeded, isFalse);
      expect(invalidContainer.read(authProvider).isAuthenticated, isFalse);
      expect(invalidContainer.read(authProvider).user, isNull);
    });

    test('initial state is unauthenticated', () {
      final state = container.read(authProvider);

      expect(state.user, isNull);
      expect(state.isAuthenticated, isFalse);
      expect(container.read(app.currentUserIdProvider), isNull);
    });

    test('login updates authentication and application session', () async {
      final success = await container.read(authProvider.notifier).login(
            email: 'abebe@example.com',
            password: 'password123',
          );

      expect(success, isTrue);
      expect(container.read(authProvider).user, testUser);
      expect(container.read(authProvider).isAuthenticated, isTrue);
      expect(container.read(app.currentUserIdProvider), testUser.id);
      expect(
        container.read(app.currentUserRoleProvider),
        app.UserRole.jobSeeker,
      );
    });

    test('rejects invalid login credentials', () async {
      repository.user = null;
      final success = await container
          .read(authProvider.notifier)
          .login(email: 'unknown@example.com', password: 'wrongpassword');

      final state = container.read(authProvider);

      expect(success, isFalse);
      expect(state.isAuthenticated, isFalse);
      expect(state.errorMessage, 'Invalid email or password.');
    });

    test('registers a new employer successfully', () async {
      const employer = User(
        id: 'firebase-employer-456',
        fullName: 'New Employer',
        email: 'employer@example.com',
        role: UserRole.employer,
      );
      repository.user = employer;

      final success = await container.read(authProvider.notifier).register(
            fullName: 'New Employer',
            email: 'employer@example.com',
            password: 'password123',
            role: UserRole.employer,
          );

      expect(success, isTrue);
      expect(container.read(authProvider).user, employer);
      expect(container.read(app.currentUserIdProvider), employer.id);
      expect(
        container.read(app.currentUserRoleProvider),
        app.UserRole.employer,
      );
    });

    test('registration updates application session', () async {
      repository.user = testUser;
      final success = await container.read(authProvider.notifier).register(
            fullName: 'Abebe Kebede',
            email: 'abebe@example.com',
            password: 'password123',
            role: UserRole.jobSeeker,
          );

      expect(success, isTrue);
      expect(container.read(authProvider).user, testUser);
      expect(container.read(app.currentUserIdProvider), testUser.id);
      expect(
        container.read(app.currentUserRoleProvider),
        app.UserRole.jobSeeker,
      );
    });

    test('rejects registration with an existing email', () async {
      repository.user = null;
      final success = await container.read(authProvider.notifier).register(
            fullName: 'Another Abebe',
            email: 'abebe@example.com',
            password: 'password123',
            role: UserRole.jobSeeker,
          );

      expect(success, isFalse);
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        'This email is already registered.',
      );
    });

    test('failed login does not authenticate the application session',
        () async {
      repository.shouldFail = true;

      final success = await container.read(authProvider.notifier).login(
            email: 'abebe@example.com',
            password: 'wrongpassword',
          );

      expect(success, isFalse);
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(container.read(app.currentUserIdProvider), isNull);
    });

    test('login displays the API error when profile lookup fails', () async {
      repository.failure = const ApiException(
        type: ApiErrorType.notFound,
        message: 'Your account has not been registered with JobHub.',
        statusCode: 404,
        code: 'USER_NOT_REGISTERED',
      );

      final success = await container.read(authProvider.notifier).login(
            email: 'abebe@example.com',
            password: 'password123',
          );

      expect(success, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        'Your account has not been registered with JobHub.',
      );
      expect(container.read(app.currentUserIdProvider), isNull);
    });

    test('clearError removes the previous authentication error', () async {
      repository.failure = const ApiException(
        type: ApiErrorType.notFound,
        message: 'Your account has not been registered with JobHub.',
        statusCode: 404,
        code: 'USER_NOT_REGISTERED',
      );

      await container.read(authProvider.notifier).login(
            email: 'abebe@example.com',
            password: 'password123',
          );
      container.read(authProvider.notifier).clearError();

      expect(container.read(authProvider).errorMessage, isNull);
    });

    test('registration explains when Firebase email is already in use',
        () async {
      repository.failure = firebase.FirebaseAuthException(
        code: 'email-already-in-use',
      );

      final success = await container.read(authProvider.notifier).register(
            fullName: 'Abebe Kebede',
            email: 'abebe@example.com',
            password: 'password123',
            role: UserRole.jobSeeker,
          );

      expect(success, isFalse);
      expect(
        container.read(authProvider).errorMessage,
        'This email is already registered.',
      );
    });

    test('logout clears authentication and application session', () async {
      await container.read(authProvider.notifier).login(
            email: 'abebe@example.com',
            password: 'password123',
          );

      await container.read(authProvider.notifier).logout();

      expect(repository.loggedOut, isTrue);
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(container.read(app.currentUserIdProvider), isNull);
    });

    test('failed logout preserves the application session', () async {
      await container.read(authProvider.notifier).login(
            email: 'abebe@example.com',
            password: 'password123',
          );

      repository.shouldFail = true;

      await container.read(authProvider.notifier).logout();

      expect(
        container.read(app.currentUserIdProvider),
        testUser.id,
      );
      expect(container.read(authProvider).isAuthenticated, isTrue);
    });

    test('restoreSession restores authenticated user and signs out when null',
        () async {
      await container.read(authProvider.notifier).restoreSession();

      expect(container.read(authProvider).user, testUser);
      expect(container.read(app.currentUserIdProvider), testUser.id);
      expect(container.read(app.currentUserRoleProvider), app.UserRole.jobSeeker);

      repository.user = null;
      await container.read(authProvider.notifier).restoreSession();

      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(container.read(app.currentUserIdProvider), isNull);
    });
  });
}
