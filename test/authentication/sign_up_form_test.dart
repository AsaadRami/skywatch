import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/authentication/presentation/screens/sign_up_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

Widget _wrap(Widget child, FakeAuthRepository fake) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(fake),
      userProfileRepositoryProvider.overrideWithValue(
        FakeUserProfileRepository(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('registration form validation: empty fields', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const SignUpScreen(), fake));
    await tester.pump();

    await tester.tap(find.text('Create Account'));
    await tester.pump();

    expect(find.text('Please enter your full name.'), findsOneWidget);
    expect(find.text('Please enter your email address.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(find.text('Please confirm your password.'), findsOneWidget);
    expect(fake.registerCount, 0);
  });

  testWidgets('password confirmation must match', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const SignUpScreen(), fake));
    await tester.pump();

    await tester.enterText(_field('Full name'), 'Test Pilot');
    await tester.enterText(_field('Email'), 'pilot@skywatch.app');
    await tester.enterText(_field('Password'), 'password1');
    await tester.enterText(_field('Confirm password'), 'password2');
    await tester.tap(find.text('Create Account'));
    await tester.pump();

    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(fake.registerCount, 0);
  });

  testWidgets('valid registration calls repository', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const SignUpScreen(), fake));
    await tester.pump();

    await tester.enterText(_field('Full name'), 'Test Pilot');
    await tester.enterText(_field('Email'), 'pilot@skywatch.app');
    await tester.enterText(_field('Password'), 'password1');
    await tester.enterText(_field('Confirm password'), 'password1');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    await tester.pump();

    expect(fake.registerCount, 1);
    expect(fake.lastName, 'Test Pilot');
    expect(fake.lastEmail, 'pilot@skywatch.app');
  });

  testWidgets('Google Sign-Up button calls repository', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const SignUpScreen(), fake));
    await tester.pump();

    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    await tester.pump();

    expect(fake.googleSignInCount, 1);
  });
}
