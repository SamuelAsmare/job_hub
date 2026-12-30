import 'package:firebase_auth/firebase_auth.dart' as firebase;

import '../../../../core/errors/api_exception.dart';

class AuthFirebaseDataSource {
  AuthFirebaseDataSource({
    firebase.FirebaseAuth? firebaseAuth,
  }) : _firebaseAuth = firebaseAuth ?? firebase.FirebaseAuth.instance;

  final firebase.FirebaseAuth _firebaseAuth;

  Future<bool> isEmailVerified({bool reload = true}) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return false;
    if (reload) {
      try {
        await user.reload();
      } catch (_) {}
    }
    return _firebaseAuth.currentUser?.emailVerified ?? false;
  }

  Future<firebase.UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    if (!(await isEmailVerified())) {
      try {
        await _firebaseAuth.currentUser?.sendEmailVerification();
      } catch (_) {}
      await _firebaseAuth.signOut();
      throw const ApiException(
        type: ApiErrorType.forbidden,
        statusCode: 403,
        message:
            'Please verify your email address before signing in. A verification link has been sent to your inbox.',
      );
    }

    return credential;
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    final currentUser = _firebaseAuth.currentUser;
    if (currentUser != null &&
        currentUser.email?.toLowerCase() == normalizedEmail.toLowerCase()) {
      await currentUser.updateDisplayName(fullName.trim());
      return;
    }

    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    await credential.user?.updateDisplayName(fullName.trim());
    try {
      await credential.user?.sendEmailVerification();
    } catch (_) {
      // Do not fail registration if verification email delivery is unavailable.
    }
  }

  Future<void> logout() {
    return _firebaseAuth.signOut();
  }

  firebase.User? get currentUser => _firebaseAuth.currentUser;

  Stream<firebase.User?> get authStateChanges {
    return _firebaseAuth.authStateChanges();
  }

  Future<String?> getIdToken() async {
    return _firebaseAuth.currentUser?.getIdToken();
  }
}
