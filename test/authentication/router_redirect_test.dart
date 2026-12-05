import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/app/router.dart';
import 'package:skywatch/features/authentication/domain/entities/user_entity.dart';

const UserEntity _user = UserEntity(uid: 'u1', email: 'u@skywatch.app');

void main() {
  group('resolveAuthRedirect', () {
    test('splash always allowed', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.splash,
          authState: const AsyncData<UserEntity?>(null),
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          location: AppRoutes.splash,
          authState: const AsyncData<UserEntity?>(_user),
        ),
        isNull,
      );
    });

    test('unauthenticated cannot access protected Home -> /login', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.home,
          authState: const AsyncData<UserEntity?>(null),
        ),
        AppRoutes.login,
      );
    });

    test('authenticated can access protected Home', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.home,
          authState: const AsyncData<UserEntity?>(_user),
        ),
        isNull,
      );
    });

    test('authenticated cannot access Login -> /home', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.login,
          authState: const AsyncData<UserEntity?>(_user),
        ),
        AppRoutes.home,
      );
    });

    test('authenticated cannot access Sign Up -> /home', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.signUp,
          authState: const AsyncData<UserEntity?>(_user),
        ),
        AppRoutes.home,
      );
    });

    test('authenticated cannot access Onboarding -> /home', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.onboarding,
          authState: const AsyncData<UserEntity?>(_user),
        ),
        AppRoutes.home,
      );
    });

    test('unauthenticated can access Login', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.login,
          authState: const AsyncData<UserEntity?>(null),
        ),
        isNull,
      );
    });

    test('unauthenticated can access Onboarding', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.onboarding,
          authState: const AsyncData<UserEntity?>(null),
        ),
        isNull,
      );
    });

    test('while auth state is loading, do not force redirect', () {
      expect(
        resolveAuthRedirect(
          location: AppRoutes.home,
          authState: AsyncLoading<UserEntity?>(),
        ),
        isNull,
      );
    });

    test('no provider mutation happens in redirect (pure read)', () {
      // Calling repeatedly with same input yields same result; no side effects.
      const state = AsyncData<UserEntity?>(_user);
      expect(
        resolveAuthRedirect(location: AppRoutes.login, authState: state),
        AppRoutes.home,
      );
      expect(
        resolveAuthRedirect(location: AppRoutes.login, authState: state),
        AppRoutes.home,
      );
    });
  });
}
