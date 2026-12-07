import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_exception.dart';

class AuthRepository {
  AuthRepository(this._auth);

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signIn({required String email, required String password}) async {
    await _guard(() => _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password));
  }

  Future<void> register({required String email, required String password}) async {
    await _guard(() => _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password));
  }

  Future<void> sendPasswordReset(String email) async {
    await _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  Future<void> signOut() => _auth.signOut();

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw authException(e.code);
    }
  }
}
