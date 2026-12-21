import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app;
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/domain/repositories/auth_repository.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';

class FakeAuthRepository implements AuthRepository {
  User? user;
  bool shouldFail = false;
  bool loggedOut = false;

  @override
  Future<User?> login(String email, String password) async {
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
    test('starts unauthenticated', () {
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
      expect(container.read(app.currentUserIdProvider), testUser.id);
      expect(
        container.read(app.currentUserRoleProvider),
        app.UserRole.jobSeeker,
      );
    });

    test('registration updates application session', () async {
      final success = await container.read(authProvider.notifier).register(
            fullName: 'Abebe Kebede',
            email: 'abebe@example.com',
            password: 'password123',
            role: UserRole.jobSeeker,
          );

      expect(success, isTrue);
      expect(container.read(app.currentUserIdProvider), testUser.id);
      expect(
        container.read(app.currentUserRoleProvider),
        app.UserRole.jobSeeker,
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
  });
}
