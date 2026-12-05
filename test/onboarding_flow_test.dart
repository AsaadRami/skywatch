import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/app/app.dart';
import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/authentication/presentation/screens/login_screen.dart';
import 'package:skywatch/features/onboarding/presentation/screens/onboarding_screen.dart';

import 'fakes/fake_auth_repository.dart';

/// Boots the app with mock SharedPreferences and advances past the splash
/// screen's intro animation. Any Riverpod lifecycle exception (e.g. provider
/// mutation during widget building) would fail the test.
Future<SharedPreferences> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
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

  // Let the splash intro (2s) finish, flush async pref read + navigation.
  await tester.pump(const Duration(seconds: 3));
  await tester.pump();
  await tester.pumpAndSettle();

  return sharedPreferences;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'first launch: Splash -> Onboarding -> Login, no Riverpod lifecycle errors',
    (tester) async {
      final sharedPreferences = await _pumpApp(tester);

      // Splash routed to onboarding on first launch.
      expect(find.byType(OnboardingScreen), findsOneWidget);

      // Page 1.
      expect(find.text('See Planes Live'), findsOneWidget);

      // Next -> Page 2.
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Follow Any Flight'), findsOneWidget);

      // Next -> Page 3.
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Discover Aviation'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      // Get Started -> Login.
      await tester.tap(find.text('Get Started'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Onboarding completion persisted.
      expect(
        sharedPreferences.getBool(AppConstants.onboardingCompletedKey) ?? false,
        isTrue,
      );
    },
  );

  testWidgets(
    'returning user: Splash -> Login (onboarding skipped), no lifecycle errors',
    (tester) async {
      await _pumpApp(
        tester,
        initialPrefs: <String, Object>{
          AppConstants.onboardingCompletedKey: true,
        },
      );

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    },
  );

  testWidgets('Skip on onboarding completes and routes to Login', (
    tester,
  ) async {
    final sharedPreferences = await _pumpApp(tester);

    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(
      sharedPreferences.getBool(AppConstants.onboardingCompletedKey) ?? false,
      isTrue,
    );
  });
}
