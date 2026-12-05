import 'dart:async';

import 'package:skywatch/features/authentication/domain/entities/auth_failure.dart';
import 'package:skywatch/features/authentication/domain/entities/user_entity.dart';
import 'package:skywatch/features/authentication/domain/repositories/auth_repository.dart';

/// Test fake [AuthRepository]; no real Firebase, no fake successful responses
/// for production code — only used in tests.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({UserEntity? user}) : _user = user;

  UserEntity? _user;
  final StreamController<UserEntity?> _controller =
      StreamController<UserEntity?>.broadcast();

  // Captured calls for verification.
  int signInWithEmailCount = 0;
  int registerCount = 0;
  int googleSignInCount = 0;
  int sendPasswordResetCount = 0;
  int signOutCount = 0;
  String? lastEmail;
  String? lastPassword;
  String? lastName;
  String? lastResetEmail;

  /// When set, the next operation throws this [AuthFailure].
  AuthFailure? nextFailure;

  /// Controllable stream used to drive `authStateChanges`.
  Stream<UserEntity?> get authStateStream => _controller.stream;

  static const UserEntity testUser = UserEntity(
    uid: 'test-uid',
    email: 'test@skywatch.app',
    displayName: 'Test Pilot',
    provider: 'password',
    emailVerified: true,
  );

  @override
  Stream<UserEntity?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  UserEntity? get currentUser => _user;

  void setUser(UserEntity? user) {
    _user = user;
    _controller.add(user);
  }

  void emitAuthState(UserEntity? user) => _controller.add(user);

  @override
  Future<UserEntity> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInWithEmailCount++;
    lastEmail = email;
    lastPassword = password;
    _throwIfSet();
    _user = testUser;
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<UserEntity> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCount++;
    lastName = name;
    lastEmail = email;
    lastPassword = password;
    _throwIfSet();
    _user = testUser.copyWith(
      displayName: name,
      email: email,
      provider: 'password',
    );
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    googleSignInCount++;
    _throwIfSet();
    _user = testUser.copyWith(provider: 'google.com');
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    sendPasswordResetCount++;
    lastResetEmail = email;
    _throwIfSet();
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    _user = null;
    _controller.add(null);
  }

  void _throwIfSet() {
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      throw failure;
    }
  }

  void dispose() => _controller.close();
}
