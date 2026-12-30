import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../core/providers/api_client_provider.dart';
import '../../../../core/providers/app_providers.dart' as app;
import '../../data/datasources/auth_firebase_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/models/user.dart';
import '../../domain/repositories/auth_repository.dart';

String _authErrorMessage(Object error, String fallback) {
  if (error is ApiException) return error.message;

  if (error is firebase.FirebaseAuthException) {
    return switch (error.code) {
      'email-already-in-use' => 'This email is already registered.',
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' =>
        'Invalid email or password.',
      'network-request-failed' =>
        'Unable to reach the authentication service. Check your connection.',
      _ => fallback,
    };
  }

  return fallback;
}

/// Provides Firebase authentication.
final authFirebaseDataSourceProvider = Provider<AuthFirebaseDataSource>((ref) {
  return AuthFirebaseDataSource();
});

/// Provides the authentication repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authFirebaseDataSourceProvider),
    ref.watch(apiClientProvider),
  );
});

const _cachedAuthUserKey = 'job_hub_cached_auth_user';

/// Optional initial authenticated user injected at startup from local cache.
final initialAuthUserProvider = Provider<User?>((ref) => null);

Future<void> saveCachedAuthUser(User user) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cachedAuthUserKey,
      jsonEncode({
        'id': user.id,
        'fullName': user.fullName,
        'email': user.email,
        'role': user.role.name,
        'profileImage': user.profileImage,
      }),
    );
  } catch (_) {}
}

Future<User?> readCachedAuthUser() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedAuthUserKey);
    if (raw == null || raw.trim().isEmpty) return null;
    final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final role = switch (json['role']) {
      'jobSeeker' => UserRole.jobSeeker,
      'employer' => UserRole.employer,
      _ => null,
    };
    if (role == null) return null;
    final id = json['id'] as String?;
    final fullName = json['fullName'] as String?;
    final email = json['email'] as String?;
    if (id == null || id.trim().isEmpty || fullName == null || email == null) {
      return null;
    }
    return User(
      id: id,
      fullName: fullName,
      email: email,
      role: role,
      profileImage: json['profileImage'] as String?,
    );
  } catch (_) {
    return null;
  }
}

Future<void> clearCachedAuthUser() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedAuthUserKey);
  } catch (_) {}
}

/// Authentication state.
class AuthState {
  const AuthState({this.user, this.isLoading = false, this.errorMessage});

  final User? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null && user!.id.trim().isNotEmpty;

  AuthState copyWith({
    User? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

/// Manages authentication operations and application session state.
class AuthController extends Notifier<AuthState> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  void _syncAppSession(User user) {
    final role = switch (user.role) {
      UserRole.jobSeeker => app.UserRole.jobSeeker,
      UserRole.employer => app.UserRole.employer,
    };

    ref.read(app.appSessionProvider.notifier).signIn(
          userId: user.id,
          role: role,
        );
  }

  @override
  AuthState build() {
    final initialUser = ref.read(initialAuthUserProvider);
    if (initialUser != null && initialUser.id.trim().isNotEmpty) {
      return AuthState(user: initialUser);
    }
    return const AuthState();
  }

  /// Refreshes the persisted Firebase session against `/auth/me`.
  Future<void> restoreSession() async {
    try {
      final user = await _repository.getCurrentUser();
      if (user == null || user.id.trim().isEmpty) {
        unawaited(clearCachedAuthUser());
        ref.read(app.appSessionProvider.notifier).signOut();
        state = const AuthState();
        return;
      }
      unawaited(saveCachedAuthUser(user));
      _syncAppSession(user);
      state = AuthState(user: user);
    } catch (_) {
      // Keep any cached session active if the backend is temporarily unreachable.
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Please enter your email and password.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final user = await _repository.login(email, password);

      if (user == null) {
        state = const AuthState(
          errorMessage: 'Invalid email or password.',
        );
        return false;
      }

      if (user.id.trim().isEmpty) {
        state = const AuthState(
          errorMessage: 'Unable to authenticate this account.',
        );
        return false;
      }

      unawaited(saveCachedAuthUser(user));
      _syncAppSession(user);
      state = AuthState(user: user);
      return true;
    } catch (error) {
      state = AuthState(
        errorMessage: _authErrorMessage(
          error,
          'Something went wrong. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (fullName.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Please complete all required fields.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final user = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
      );

      if (user == null) {
        state = const AuthState(
          errorMessage: 'This email is already registered.',
        );
        return false;
      }

      if (user.id.trim().isEmpty) {
        state = const AuthState(
          errorMessage: 'Unable to authenticate this account.',
        );
        return false;
      }

      unawaited(saveCachedAuthUser(user));
      _syncAppSession(user);
      state = AuthState(user: user);
      return true;
    } catch (error) {
      state = AuthState(
        errorMessage: _authErrorMessage(
          error,
          'Registration failed. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      await _repository.logout();
      unawaited(clearCachedAuthUser());
      ref.read(app.appSessionProvider.notifier).signOut();
      state = const AuthState();
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to log out. Please try again.',
      );
    }
  }
}

/// Exposes authentication state.
final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Exposes the currently authenticated user.
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authProvider.select((state) => state.user));
});
