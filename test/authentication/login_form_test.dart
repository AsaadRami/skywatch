import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/authentication/presentation/screens/login_screen.dart';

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

void main() {
  testWidgets('login form validation: empty fields', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();

    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('Please enter your email address.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(fake.signInWithEmailCount, 0);
  });

  testWidgets('login form validation: invalid email', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'not-an-email',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password1',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('Please enter a valid email address.'), findsOneWidget);
    expect(fake.signInWithEmailCount, 0);
  });

  testWidgets('login form validation: short password', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'a@b.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'short',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
    expect(fake.signInWithEmailCount, 0);
  });

  testWidgets('valid login calls repository', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'a@b.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password1',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    await tester.pump();

    expect(fake.signInWithEmailCount, 1);
    expect(fake.lastEmail, 'a@b.com');
  });

  testWidgets('password visibility toggle', (tester) async {
    final fake = FakeAuthRepository();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });
}
