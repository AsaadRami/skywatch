import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/authentication/domain/entities/auth_failure.dart';
import 'package:skywatch/features/authentication/domain/entities/user_entity.dart';
import 'package:skywatch/features/authentication/presentation/controllers/auth_controller.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

ProviderContainer _container(FakeAuthRepository fake) {
  return ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(fake),
      userProfileRepositoryProvider.overrideWithValue(
        FakeUserProfileRepository(),
      ),
    ],
  );
}

void main() {
  test('sign in success -> AsyncData and repository called', () async {
    final fake = FakeAuthRepository();
    final container = _container(fake);
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .signInWithEmailAndPassword(email: 'a@b.com', password: 'password1');

    expect(fake.signInWithEmailCount, 1);
    expect(fake.lastEmail, 'a@b.com');
    expect(fake.lastPassword, 'password1');
    expect(container.read(authControllerProvider).hasValue, isTrue);
    expect(container.read(authControllerProvider).error, isNull);
  });

  test('sign in failure -> AsyncError with AuthFailure (not raw)', () async {
    final fake = FakeAuthRepository()
      ..nextFailure = const AuthFailure(
        code: AuthFailureCode.wrongPassword,
        message: 'Incorrect password.',
      );
    final container = _container(fake);
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .signInWithEmailAndPassword(email: 'a@b.com', password: 'nope');

    final state = container.read(authControllerProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<AuthFailure>());
    expect((state.error! as AuthFailure).code, AuthFailureCode.wrongPassword);
  });

  test('register success -> AsyncData, repository called', () async {
    final fake = FakeAuthRepository();
    final container = _container(fake);
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .registerWithEmailAndPassword(
          name: 'Pilot',
          email: 'pilot@skywatch.app',
          password: 'password1',
        );

    expect(fake.registerCount, 1);
    expect(fake.lastName, 'Pilot');
    expect(container.read(authControllerProvider).hasError, isFalse);
  });

  test('register failure surfaces AuthFailure', () async {
    final fake = FakeAuthRepository()
      ..nextFailure = const AuthFailure(
        code: AuthFailureCode.emailAlreadyInUse,
        message: 'An account already exists with this email.',
      );
    final container = _container(fake);
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .registerWithEmailAndPassword(
          name: 'Pilot',
          email: 'pilot@skywatch.app',
          password: 'password1',
        );

    expect(container.read(authControllerProvider).error, isA<AuthFailure>());
  });

  test('Google sign-in success -> AsyncData', () async {
    final fake = FakeAuthRepository();
    final container = _container(fake);
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).signInWithGoogle();

    expect(fake.googleSignInCount, 1);
    expect(container.read(authControllerProvider).hasError, isFalse);
  });

  test('Google cancellation surfaces cancelled AuthFailure', () async {
    final fake = FakeAuthRepository()
      ..nextFailure = const AuthFailure(
        code: AuthFailureCode.cancelled,
        message: 'Sign-in was cancelled.',
      );
    final container = _container(fake);
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).signInWithGoogle();

    final error = container.read(authControllerProvider).error;
    expect(error, isA<AuthFailure>());
    expect((error! as AuthFailure).code, AuthFailureCode.cancelled);
  });

  test('sendPasswordResetEmail success', () async {
    final fake = FakeAuthRepository();
    final container = _container(fake);
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .sendPasswordResetEmail('a@b.com');

    expect(fake.sendPasswordResetCount, 1);
    expect(fake.lastResetEmail, 'a@b.com');
  });

  test('signOut success', () async {
    final fake = FakeAuthRepository(user: FakeAuthRepository.testUser);
    final container = _container(fake);
    addTearDown(container.dispose);

    await container.read(authControllerProvider.notifier).signOut();

    expect(fake.signOutCount, 1);
    expect(container.read(authControllerProvider).hasError, isFalse);
  });

  test('duplicate submissions are prevented while loading', () async {
    final completer = Completer<UserEntity>();
    final fake = _SlowFakeAuthRepository(completer);
    final container = _container(fake);
    addTearDown(container.dispose);

    final controller = container.read(authControllerProvider.notifier);
    final first = controller.signInWithEmailAndPassword(
      email: 'a@b.com',
      password: 'password1',
    );
    final second = controller.signInWithEmailAndPassword(
      email: 'a@b.com',
      password: 'password1',
    );

    expect(container.read(authControllerProvider).isLoading, isTrue);

    completer.complete(FakeAuthRepository.testUser);
    await Future.wait(<Future<void>>[first, second]);

    expect(fake.signInWithEmailCount, 1);
  });

  test('auth state stream reflects Firebase source of truth', () async {
    final fake = FakeAuthRepository();
    final container = _container(fake);
    addTearDown(container.dispose);

    final subscription = container.listen(authStateProvider, (prev, next) {});
    addTearDown(subscription.close);

    // Let the initial (null) emission arrive.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(authStateProvider).value, isNull);
    expect(container.read(authStateProvider).hasValue, isTrue);

    // Emit an authenticated user; provider must update reactively.
    fake.emitAuthState(FakeAuthRepository.testUser);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final user = container.read(authStateProvider).value;
    expect(user, isA<UserEntity>());
    expect(user!.uid, FakeAuthRepository.testUser.uid);
  });
}

class _SlowFakeAuthRepository extends FakeAuthRepository {
  _SlowFakeAuthRepository(this.completer);
  final Completer<UserEntity> completer;

  @override
  Future<UserEntity> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInWithEmailCount++;
    return completer.future;
  }
}
