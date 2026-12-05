import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/app/app.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';

import 'fakes/fake_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SkyWatch app builds and shows splash branding', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final sharedPreferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          // No real Firebase in tests.
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const SkyWatchApp(),
      ),
    );

    // First frame renders without throwing.
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text(AppConstants.appName), findsWidgets);
    expect(find.text(AppConstants.appTagline), findsOneWidget);
  });

  test('onboarding completion persists via SharedPreferences', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final sharedPreferences = await SharedPreferences.getInstance();

    expect(
      sharedPreferences.getBool(AppConstants.onboardingCompletedKey) ?? false,
      isFalse,
    );

    await sharedPreferences.setBool(AppConstants.onboardingCompletedKey, true);

    expect(
      sharedPreferences.getBool(AppConstants.onboardingCompletedKey) ?? false,
      isTrue,
    );
  });
}
