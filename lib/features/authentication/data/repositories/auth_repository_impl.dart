import '../../domain/entities/user_entity.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/user_profile_repository.dart';
import '../datasources/auth_remote_data_source.dart';

/// [AuthRepository] backed by [AuthRemoteDataSource] (Firebase Auth) and
/// [UserProfileRepository] (Firestore profiles).
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required UserProfileRepository userProfileRepository,
  }) : _remote = remoteDataSource,
       _profiles = userProfileRepository;

  final AuthRemoteDataSource _remote;
  final UserProfileRepository _profiles;

  static const String passwordProvider = 'password';
  static const String googleProvider = 'google.com';

  @override
  Stream<UserEntity?> authStateChanges() => _remote.authStateChanges();

  @override
  UserEntity? get currentUser => _remote.currentUser;

  @override
  Future<UserEntity> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _remote.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<UserEntity> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await _remote.registerWithEmailAndPassword(
      name: name,
      email: email,
      password: password,
    );
    await _ensureProfile(
      user,
      provider: passwordProvider,
      nameOverride: name.trim(),
    );
    return user;
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    final user = await _remote.signInWithGoogle();
    await _ensureProfile(user, provider: googleProvider);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _remote.sendPasswordResetEmail(email);

  @override
  Future<void> signOut() => _remote.signOut();

  /// Create the profile if missing; merge non-null fields otherwise. Preserves
  /// `createdAt`, `provider`, and any fields not supplied. Never overwrites
  /// existing data unnecessarily.
  Future<void> _ensureProfile(
    UserEntity user, {
    required String provider,
    String? nameOverride,
  }) async {
    UserProfile? existing;
    try {
      existing = await _profiles.getUserProfile(user.uid);
    } catch (_) {
      // If reading fails, still attempt a merge write below.
      existing = null;
    }

    final profile = UserProfile(
      uid: user.uid,
      name: nameOverride ?? user.displayName ?? existing?.name,
      email: user.email ?? existing?.email,
      photoUrl: user.photoUrl ?? existing?.photoUrl,
      provider: existing?.provider ?? provider,
    );

    await _profiles.createOrUpdateProfile(profile);
  }
}
