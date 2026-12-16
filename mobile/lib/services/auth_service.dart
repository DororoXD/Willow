import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../core/cache.dart';
import 'willow_api.dart';

/// Firebase Authentication (FR-11): email/password with display name, Google login,
/// password reset email and sign-out.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  bool _googleReady = false;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> signUp({required String name, required String email, required String password}) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user?.updateDisplayName(name);
    await WillowApi.instance.createProfile(name: name, email: email);
  }

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  /// Google login auto-fills the display name from the Google account.
  /// Android: add your SHA-1 fingerprint in Firebase Console for this to work.
  Future<void> signInWithGoogle() async {
    final cred = kIsWeb ? await _auth.signInWithPopup(GoogleAuthProvider()) : await _googleOnDevice();
    final user = cred.user;
    if (user != null && (cred.additionalUserInfo?.isNewUser ?? false)) {
      await WillowApi.instance.createProfile(
        name: user.displayName ?? 'Friend',
        email: user.email ?? '',
      );
    }
  }

  Future<UserCredential> _googleOnDevice() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize();
      _googleReady = true;
    }
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    return _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() async {
    await LocalCache.clear();
    if (!kIsWeb && _googleReady) await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }

  /// Friendly messages for the most common Firebase errors.
  static String messageFor(Object e) {
    if (e is FirebaseAuthException) {
      return switch (e.code) {
        'invalid-email' => 'That email address looks wrong.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email or password is incorrect.',
        'email-already-in-use' => 'An account already exists for that email.',
        'weak-password' => 'Use at least 6 characters for your password.',
        'network-request-failed' => 'No internet connection.',
        'too-many-requests' => 'Too many attempts. Try again in a few minutes.',
        _ => e.message ?? 'Something went wrong. Please try again.',
      };
    }
    if (e is GoogleSignInException) {
      return e.code == GoogleSignInExceptionCode.canceled
          ? 'Google sign-in was cancelled.'
          : 'Google sign-in failed. Please try again or use email.';
    }
    return e.toString();
  }
}
