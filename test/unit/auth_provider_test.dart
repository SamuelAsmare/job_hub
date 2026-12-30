import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/errors/api_exception.dart';
import 'package:job_hub/core/providers/app_providers.dart' as app;
import 'package:job_hub/features/authentication/domain/models/user.dart';
import 'package:job_hub/features/authentication/domain/repositories/auth_repository.dart';
import 'package:job_hub/features/authentication/presentation/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  User? nextUser;
  Object? nextError;
  int logoutCalls = 0;

  @override
  Future<User?> login(String email, String password) async {
    if (nextError != null) throw nextError!;
    return nextUser;
  }

  @override
  Future<User?> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (nextError != null) throw nextError!;
    return nextUser;
  }

  @override
  Future<void> logout() async {
    if (nextError != null) throw nextError!;
    logoutCalls++;
  }

  @override
  Future<User?> getCurrentUser() async {
    if (nextError != null) throw nextError!;
    return nextUser;
  }
}

void main() {
  const testUser = User(
    id: 'user_1',
    fullName: 'Test Seeker',
    email: 'seeker@example.com',
    role: UserRole.jobSeeker,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ProviderContainer makeContainer(_FakeAuthRepository repo, {User? initialUser}) {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        initialAuthUserProvider.overrideWithValue(initialUser),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('AuthController', () {
    test('rejects empty email or password on login without calling repository', () async {
      final repo = _FakeAuthRepository()..nextUser = testUser;
      final container = makeContainer(repo);

      final ok = await container.read(authProvider.notifier).login(
            email: '   ',
            password: '',
          );

      expect(ok, isFalse);
      expect(container.read(authProvider).errorMessage, 'Please enter your email and password.');
      expect(container.read(authProvider).isAuthenticated, isFalse);
    });

    test('login sets authenticated user and syncs appSession', () async {
      final repo = _FakeAuthRepository()..nextUser = testUser;
      final container = makeContainer(repo);

      final ok = await container.read(authProvider.notifier).login(
            email: 'seeker@example.com',
            password: 'secret',
          );

      expect(ok, isTrue);
      expect(container.read(authProvider).user, testUser);
      expect(container.read(currentUserProvider), testUser);
      expect(container.read(app.currentUserIdProvider), 'user_1');
      expect(container.read(app.currentUserRoleProvider), app.UserRole.jobSeeker);
    });

    test('login maps ApiException message and clearError resets it', () async {
      final repo = _FakeAuthRepository()
        ..nextError = const ApiException(
          type: ApiErrorType.unauthorized,
          message: 'Invalid credentials',
          statusCode: 401,
        );
      final container = makeContainer(repo);

      final ok = await container.read(authProvider.notifier).login(
            email: 'seeker@example.com',
            password: 'wrong',
          );

      expect(ok, isFalse);
      expect(container.read(authProvider).errorMessage, 'Invalid credentials');

      container.read(authProvider.notifier).clearError();
      expect(container.read(authProvider).errorMessage, isNull);
    });

    test('register validates fields and creates employer session', () async {
      const employer = User(
        id: 'emp_1',
        fullName: 'Acme Corp',
        email: 'hr@acme.test',
        role: UserRole.employer,
      );
      final repo = _FakeAuthRepository()..nextUser = employer;
      final container = makeContainer(repo);

      final invalid = await container.read(authProvider.notifier).register(
            fullName: '',
            email: 'hr@acme.test',
            password: 'secret',
            role: UserRole.employer,
          );
      expect(invalid, isFalse);

      final ok = await container.read(authProvider.notifier).register(
            fullName: 'Acme Corp',
            email: 'hr@acme.test',
            password: 'secret',
            role: UserRole.employer,
          );
      expect(ok, isTrue);
      expect(container.read(authProvider).user, employer);
      expect(container.read(app.currentUserRoleProvider), app.UserRole.employer);
    });

    test('restoreSession and logout update auth and appSession state', () async {
      final repo = _FakeAuthRepository()..nextUser = testUser;
      final container = makeContainer(repo);

      await container.read(authProvider.notifier).restoreSession();
      expect(container.read(authProvider).isAuthenticated, isTrue);

      await container.read(authProvider.notifier).logout();
      expect(repo.logoutCalls, 1);
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(container.read(app.currentUserIdProvider), isNull);
    });
  });
}
