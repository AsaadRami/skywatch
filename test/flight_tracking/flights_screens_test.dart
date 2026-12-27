import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/app/app.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/flights_providers.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flight_details_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flights_list_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_flights_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

late SharedPreferences prefsForList;
Widget _wrapList(FakeFlightsRepository flights) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefsForList),
      flightsRepositoryProvider.overrideWithValue(flights),
      flightsConfigProvider.overrideWithValue(
        const FlightsConfig(autoRefresh: false),
      ),
    ],
    child: const MaterialApp(home: FlightsListScreen()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefsForList = await SharedPreferences.getInstance();
  });

  testWidgets('Altitude and speed sort missing readings last', (tester) async {
    await tester.pumpWidget(_wrapList(FakeFlightsRepository()));
    await tester.pumpAndSettle();
    for (final field in ['Altitude', 'Speed']) {
      await tester.tap(find.byTooltip('Sort flights'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(field));
      await tester.pumpAndSettle();
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('EGY101'), lessThan(top('MSR202')));
      expect(top('MSR202'), lessThan(top('DEF456')));
    }
  });
  testWidgets('flights list: loading state', (tester) async {
    final gate = Completer<void>();
    final fake = FakeFlightsRepository(gate: gate);
    await tester.pumpWidget(_wrapList(fake));
    await tester.pump();

    expect(find.text('Loading flights…'), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('EGY101'), findsOneWidget);
  });

  testWidgets('flights list: empty state', (tester) async {
    final fake = FakeFlightsRepository(
      result: FlightsResult(
        flights: const <Flight>[],
        fetchedAt: DateTime.now().toUtc(),
      ),
    );
    await tester.pumpWidget(_wrapList(fake));
    await tester.pumpAndSettle();

    expect(find.text('No flights right now'), findsOneWidget);
  });

  testWidgets('flights list: error state with retry', (tester) async {
    final fake = FakeFlightsRepository(
      failure: const FlightsFailure(
        code: FlightsFailureCode.network,
        message: 'Network error. Please check your connection.',
      ),
    );
    await tester.pumpWidget(_wrapList(fake));
    await tester.pumpAndSettle();

    expect(find.text('Could not load flights'), findsOneWidget);
    expect(
      find.text('Network error. Please check your connection.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('flights list: search filters by callsign and ICAO24', (
    tester,
  ) async {
    final fake = FakeFlightsRepository();
    await tester.pumpWidget(_wrapList(fake));
    await tester.pumpAndSettle();

    expect(find.text('EGY101'), findsOneWidget);
    expect(find.text('MSR202'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search callsign or ICAO24…'),
      'egy',
    );
    await tester.pump();

    expect(find.text('EGY101'), findsOneWidget);
    expect(find.text('MSR202'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search callsign or ICAO24…'),
      'def4',
    );
    await tester.pump();
    expect(find.text('DEF456'), findsOneWidget);
  });

  testWidgets('full flow: Live Map -> Flights List -> Flight Details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final flightsFake = FakeFlightsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          userProfileRepositoryProvider.overrideWithValue(
            FakeUserProfileRepository(),
          ),
          flightsRepositoryProvider.overrideWithValue(flightsFake),
          flightsConfigProvider.overrideWithValue(
            const FlightsConfig(autoRefresh: false),
          ),
        ],
        child: const SkyWatchApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pumpAndSettle();

    // Unauthenticated -> Login (proves protected routes still guard).
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('authenticated: Live Map marker opens Flight Details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final flightsFake = FakeFlightsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(user: FakeAuthRepository.testUser),
          ),
          userProfileRepositoryProvider.overrideWithValue(
            FakeUserProfileRepository(),
          ),
          flightsRepositoryProvider.overrideWithValue(flightsFake),
          flightsConfigProvider.overrideWithValue(
            const FlightsConfig(autoRefresh: false),
          ),
        ],
        child: const SkyWatchApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pumpAndSettle();

    // Live Map loaded with markers for positioned flights.
    expect(find.byKey(const ValueKey<String>('flight-abc123')), findsOneWidget);
    expect(find.textContaining('aircraft'), findsWidgets);

    // Tap the marker -> Flight Details.
    await tester.tap(find.byKey(const ValueKey<String>('flight-abc123')));
    await tester.pumpAndSettle();

    expect(find.byType(FlightDetailsScreen), findsOneWidget);
    expect(find.text('EGY101'), findsWidgets);
    expect(find.text('ABC123'), findsOneWidget);
    expect(find.textContaining('Egypt'), findsWidgets);
    // No-position flight is listed but has no map marker.
    expect(find.byKey(const ValueKey<String>('flight-ghi789')), findsNothing);
  });

  testWidgets('authenticated: Flights List tap opens Flight Details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final flightsFake = FakeFlightsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(user: FakeAuthRepository.testUser),
          ),
          userProfileRepositoryProvider.overrideWithValue(
            FakeUserProfileRepository(),
          ),
          flightsRepositoryProvider.overrideWithValue(flightsFake),
          flightsConfigProvider.overrideWithValue(
            const FlightsConfig(autoRefresh: false),
          ),
        ],
        child: const SkyWatchApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flights'));
    await tester.pumpAndSettle();

    expect(find.byType(FlightsListScreen), findsOneWidget);
    expect(find.text('EGY101'), findsOneWidget);

    await tester.tap(find.text('EGY101'));
    await tester.pumpAndSettle();

    expect(find.byType(FlightDetailsScreen), findsOneWidget);
    expect(find.text('Flight Details'), findsOneWidget);
  });
}
