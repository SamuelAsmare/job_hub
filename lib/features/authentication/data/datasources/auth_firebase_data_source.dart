import 'package:firebase_auth/firebase_auth.dart' as firebase;

class AuthFirebaseDataSource {
  AuthFirebaseDataSource({
    firebase.FirebaseAuth? firebaseAuth,
  }) : _firebaseAuth = firebaseAuth ?? firebase.FirebaseAuth.instance;

  final firebase.FirebaseAuth _firebaseAuth;

  Future<firebase.UserCredential> login({
    required String email,
    required String password,
  }) {
    return _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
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
