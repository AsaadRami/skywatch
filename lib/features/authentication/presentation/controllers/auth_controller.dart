import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/auth_failure.dart';
import '../providers/auth_providers.dart';

/// Riverpod controller exposing auth actions with `AsyncValue` state.
///
/// State = action state (`AsyncData` on success, `AsyncError(AuthFailure)` on
/// failure). It is only mutated from event handlers (never during build) and
/// never mutates other providers. Firebase remains the source of truth for
/// authentication state (`authStateProvider`).
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  bool get isSubmitting => state.isLoading;

  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _run(
      () => ref
          .read(authRepositoryProvider)
          .signInWithEmailAndPassword(email: email, password: password),
    );
  }

  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(
      () => ref
          .read(authRepositoryProvider)
          .registerWithEmailAndPassword(
            name: name,
            email: email,
            password: password,
          ),
    );
  }

  Future<void> signInWithGoogle() {
    return _run(() => ref.read(authRepositoryProvider).signInWithGoogle());
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _run(
      () => ref.read(authRepositoryProvider).sendPasswordResetEmail(email),
    );
  }

  Future<void> signOut() {
    return _run(() => ref.read(authRepositoryProvider).signOut());
  }

  Future<void> _run(Future<void> Function() action) async {
    if (state.isLoading) return; // prevent duplicate submissions
    state = const AsyncLoading<void>();
    try {
      await action();
      state = const AsyncData<void>(null);
    } on AuthFailure catch (failure, stackTrace) {
      state = AsyncError<void>(failure, stackTrace);
    } catch (error, stackTrace) {
      // Never leak raw technical exceptions to the UI.
      state = AsyncError<void>(
        const AuthFailure(
          code: AuthFailureCode.unknown,
          message: 'Something went wrong. Please try again.',
          arabicMessage: 'حدث خطأ غير متوقع. حاول مرة أخرى.',
        ),
        stackTrace,
      );
    }
  }
}

/// Provides the [AuthController].
final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
  name: 'authControllerProvider',
);
