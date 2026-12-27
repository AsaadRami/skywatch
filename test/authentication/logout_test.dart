import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/app/app.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';
import 'package:skywatch/features/authentication/domain/entities/user_profile.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/authentication/presentation/screens/login_screen.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/flights_providers.dart';
import 'package:skywatch/features/home/presentation/screens/home_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_flights_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

void main() {
  testWidgets('authenticated user reaches Home; Logout -> Login', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
    });
    final sharedPreferences = await SharedPreferences.getInstance();

    final fakeAuth = FakeAuthRepository(user: FakeAuthRepository.testUser);
    final fakeProfile = FakeUserProfileRepository(
      profile: const UserProfile(
        uid: 'test-uid',
        name: 'Test Pilot',
        email: 'test@skywatch.app',
        provider: 'password',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          userProfileRepositoryProvider.overrideWithValue(fakeProfile),
          // Phase 3: Home now hosts the Live Map; fake flight data so no
          // real OpenSky request is attempted in tests.
          flightsRepositoryProvider.overrideWithValue(FakeFlightsRepository()),
          flightsConfigProvider.overrideWithValue(
            const FlightsConfig(autoRefresh: false),
          ),
        ],
        child: const SkyWatchApp(),
      ),
    );

    // Advance past splash.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Test Pilot'), findsWidgets);

    // Logout.
    await tester.tap(find.byTooltip('Logout'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(fakeAuth.signOutCount, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('unauthenticated user cannot access Home; redirected to Login', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
    });
    final sharedPreferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          userProfileRepositoryProvider.overrideWithValue(
            FakeUserProfileRepository(),
          ),
        ],
        child: const SkyWatchApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
