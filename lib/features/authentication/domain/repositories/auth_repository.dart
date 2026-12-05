import '../entities/user_entity.dart';

/// Authentication contract backed by Firebase Authentication.
///
/// Firebase is the source of truth. Methods throw
/// `AuthFailure` (domain) on failure; callers never receive raw technical
/// exceptions.
abstract class AuthRepository {
  /// Emits the current authenticated user (or `null`) and updates on changes.
  Stream<UserEntity?> authStateChanges();

  /// Currently authenticated user, if any.
  UserEntity? get currentUser;

  /// Sign in with email + password.
  Future<UserEntity> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Register a new account with email + password, creating a profile.
  Future<UserEntity> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });

  /// Google Sign-In (web popup on Chrome; native flow on Android).
  Future<UserEntity> signInWithGoogle();

  /// Send a password-reset email.
  Future<void> sendPasswordResetEmail(String email);

  /// Sign out (Firebase + Google).
  Future<void> signOut();
}
