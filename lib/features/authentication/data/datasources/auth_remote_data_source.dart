import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/entities/auth_failure.dart';
import '../../domain/entities/user_entity.dart';
import 'auth_failure_mapper.dart';

/// Firebase Authentication data source.
///
/// Wraps [FirebaseAuth] and [GoogleSignIn]; converts platform exceptions to
/// domain [AuthFailure]. No passwords or tokens are logged.
class AuthRemoteDataSource {
  AuthRemoteDataSource({FirebaseAuth? firebaseAuth, GoogleSignIn? googleSignIn})
    : _auth = firebaseAuth ?? FirebaseAuth.instance,
      _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  /// Firebase auth state stream mapped to [UserEntity].
  Stream<UserEntity?> authStateChanges() {
    return _auth.authStateChanges().map(toUserEntity);
  }

  UserEntity? get currentUser => toUserEntity(_auth.currentUser);

  Future<UserEntity> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requireUser(credential.user);
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuth(e);
    } catch (e) {
      throw AuthFailureMapper.unknown(e);
    }
  }

  Future<UserEntity> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      final user = _requireUser(firebaseUser);

      // Best-effort: set the display name; don't fail registration on it.
      try {
        await firebaseUser?.updateDisplayName(name.trim());
        await firebaseUser?.reload();
      } catch (_) {
        // Display name is non-critical; profile is still created.
      }

      return toUserEntity(_auth.currentUser) ??
          user.copyWith(displayName: name.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuth(e);
    } catch (e) {
      throw AuthFailureMapper.unknown(e);
    }
  }

  Future<UserEntity> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Web / Chrome: Firebase Authentication Google popup flow.
        final provider = GoogleAuthProvider();
        final credential = await _auth.signInWithPopup(provider);
        return _requireUser(credential.user, providerOverride: 'google.com');
      }

      // Android (and other native): google_sign_in 7.x -> Firebase credential.
      final account = await _googleSignIn.authenticate(
        scopeHint: const <String>['email'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure(
          code: AuthFailureCode.missingIdToken,
          message: 'Google Sign-In failed. Please try again.',
          arabicMessage: 'فشل تسجيل الدخول عبر Google. حاول مرة أخرى.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _auth.signInWithCredential(credential);
      return _requireUser(userCredential.user, providerOverride: 'google.com');
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw AuthFailureMapper.fromGoogleSignIn(e);
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuth(e);
    } catch (e) {
      throw AuthFailureMapper.unknown(e);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailureMapper.fromFirebaseAuth(e);
    } catch (e) {
      throw AuthFailureMapper.unknown(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw AuthFailureMapper.unknown(e);
    } finally {
      if (!kIsWeb) {
        try {
          await _googleSignIn.signOut();
        } catch (_) {
          // Google sign-out is best-effort.
        }
      }
    }
  }

  /// Maps a Firebase [User] to a [UserEntity]; `null` stays `null`.
  @visibleForTesting
  static UserEntity? toUserEntity(User? user, {String? providerOverride}) {
    if (user == null) return null;
    String? provider = providerOverride;
    if (provider == null && user.providerData.isNotEmpty) {
      provider = user.providerData.first.providerId;
    }
    return UserEntity(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      provider: provider,
    );
  }

  UserEntity _requireUser(User? user, {String? providerOverride}) {
    final mapped = toUserEntity(user, providerOverride: providerOverride);
    if (mapped == null) {
      throw const AuthFailure(
        code: AuthFailureCode.unknown,
        message: 'Authentication failed. Please try again.',
        arabicMessage: 'فشلت المصادقة. حاول مرة أخرى.',
      );
    }
    return mapped;
  }
}
