import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skywatch/core/constants/app_constants.dart';
import 'package:skywatch/core/services/shared_preferences_service.dart';
import 'package:skywatch/features/authentication/domain/entities/user_profile.dart';
import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_statistics.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/glossary_term.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/favourite_areas_providers.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/flights_providers.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/followed_flights_providers.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/aviation_glossary_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/flight_details_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/followed_flights_screen.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/statistics_screen.dart';
import 'package:skywatch/features/profile/presentation/screens/profile_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_flights_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

Future<SharedPreferences> _prefs(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

ProviderContainer _containerWithPrefs(SharedPreferences prefs) {
  return ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('followed flights persistence', () {
    test('toggle persists and survives controller recreation', () async {
      final prefs = await _prefs(<String, Object>{});
      final container = _containerWithPrefs(prefs);
      addTearDown(container.dispose);

      final controller = container.read(followedFlightsProvider.notifier);
      expect(controller.toggle('ABC123'), isTrue);
      expect(container.read(followedFlightsProvider), contains('abc123'));
      expect(
        prefs.getStringList(AppConstants.followedFlightsKey),
        contains('abc123'),
      );

      // New container over same prefs -> still followed.
      final container2 = _containerWithPrefs(prefs);
      addTearDown(container2.dispose);
      expect(container2.read(followedFlightsProvider), contains('abc123'));

      // Toggle off removes and persists removal.
      expect(
        container2.read(followedFlightsProvider.notifier).toggle('abc123'),
        isFalse,
      );
      expect(
        prefs.getStringList(AppConstants.followedFlightsKey),
        isNot(contains('abc123')),
      );
    });
  });

  group('favourite areas persistence', () {
    test('add, dedupe by name, remove, and JSON round-trip', () async {
      final prefs = await _prefs(<String, Object>{});
      final container = _containerWithPrefs(prefs);
      addTearDown(container.dispose);
      final controller = container.read(favouriteAreasProvider.notifier);

      expect(controller.add('Cairo', BoundingBox.egypt), isTrue);
      expect(container.read(favouriteAreasProvider), hasLength(1));

      // Same name replaces instead of duplicating.
      controller.add('cairo', BoundingBox.egypt);
      expect(container.read(favouriteAreasProvider), hasLength(1));

      final container2 = _containerWithPrefs(prefs);
      addTearDown(container2.dispose);
      expect(container2.read(favouriteAreasProvider).single.name, 'cairo');

      final stored = container2.read(favouriteAreasProvider).single;
      container2.read(favouriteAreasProvider.notifier).remove(stored.id);
      expect(container2.read(favouriteAreasProvider), isEmpty);
    });

    test('malformed stored JSON yields empty list', () async {
      final prefs = await _prefs(<String, Object>{
        AppConstants.favouriteAreasKey: 'not json {{{',
      });
      final container = _containerWithPrefs(prefs);
      addTearDown(container.dispose);
      expect(container.read(favouriteAreasProvider), isEmpty);
    });

    test('blank name rejected', () async {
      final prefs = await _prefs(<String, Object>{});
      final container = _containerWithPrefs(prefs);
      addTearDown(container.dispose);
      expect(
        container
            .read(favouriteAreasProvider.notifier)
            .add('  ', BoundingBox.egypt),
        isFalse,
      );
      expect(container.read(favouriteAreasProvider), isEmpty);
    });
  });

  group('flights statistics computation', () {
    test('counts, averages, and top countries from snapshot', () {
      final stats = computeFlightsStatistics(const <Flight>[
        Flight(
          icao24: 'a1',
          originCountry: 'Egypt',
          baroAltitude: 10000,
          velocity: 250,
          latitude: 27,
          longitude: 30,
        ),
        Flight(
          icao24: 'a2',
          originCountry: 'Egypt',
          baroAltitude: null,
          velocity: 100,
          onGround: true,
        ),
        Flight(
          icao24: 'a3',
          originCountry: 'France',
          baroAltitude: 12000,
          velocity: null,
          latitude: 28,
          longitude: 31,
        ),
      ]);
      expect(stats.total, 3);
      expect(stats.airborne, 2);
      expect(stats.onGround, 1);
      expect(stats.withPosition, 2);
      expect(stats.topCountries.first.country, 'Egypt');
      expect(stats.topCountries.first.count, 2);
      expect(stats.averageAltitudeMeters, 11000);
      expect(stats.averageSpeedKmh, (250 + 100) / 2 * 3.6);
      expect(stats.maxSpeedKmh, 250 * 3.6);
    });

    test('empty response yields zeroed statistics', () {
      final stats = computeFlightsStatistics(const <Flight>[]);
      expect(stats, FlightsStatistics.empty);
      expect(stats.total, 0);
    });
  });

  group('glossary filtering', () {
    test('filters by term, abbreviation, definition, and Arabic', () {
      const terms = <GlossaryTerm>[
        GlossaryTerm(
          term: 'Squawk',
          abbreviation: 'SSR',
          definition: 'Four digit code',
          arabicTerm: 'كود',
        ),
        GlossaryTerm(term: 'METAR', definition: 'Weather report'),
      ];
      expect(filterGlossary(terms, 'ssr'), hasLength(1));
      expect(filterGlossary(terms, 'weather'), hasLength(1));
      expect(filterGlossary(terms, 'كود'), hasLength(1));
      expect(filterGlossary(terms, ''), hasLength(2));
      expect(filterGlossary(terms, 'zzz'), isEmpty);
    });
  });

  group('widgets', () {
    testWidgets('followed flights empty state', (tester) async {
      final prefs = await _prefs(<String, Object>{});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            flightsRepositoryProvider.overrideWithValue(
              FakeFlightsRepository(),
            ),
            flightsConfigProvider.overrideWithValue(
              const FlightsConfig(autoRefresh: false),
            ),
          ],
          child: const MaterialApp(home: FollowedFlightsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No followed flights yet'), findsOneWidget);
    });

    testWidgets('statistics screen derives counts from snapshot', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(await _prefs({})),
            flightsRepositoryProvider.overrideWithValue(
              FakeFlightsRepository(),
            ),
            flightsConfigProvider.overrideWithValue(
              const FlightsConfig(autoRefresh: false),
            ),
          ],
          child: const MaterialApp(home: StatisticsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      // Sample fake data: 3 flights (2 airborne, 1 on ground).
      expect(find.text('Tracked'), findsOneWidget);
      expect(find.text('Airborne'), findsOneWidget);
      expect(find.text('Egypt'), findsWidgets);
    });

    testWidgets('glossary screen searches terms', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AviationGlossaryScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('ICAO24'), findsWidgets);

      await tester.enterText(
        find.widgetWithText(TextField, 'Search terms, abbreviations…'),
        'squawk',
      );
      await tester.pump();
      expect(find.textContaining('Squawk'), findsWidgets);
      expect(find.textContaining('METAR'), findsNothing);
    });

    testWidgets('flight details follow toggle persists via provider', (
      tester,
    ) async {
      final prefs = await _prefs(<String, Object>{});
      SharedPreferences? capturedPrefs = prefs;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            flightsRepositoryProvider.overrideWithValue(
              FakeFlightsRepository(),
            ),
            flightsConfigProvider.overrideWithValue(
              const FlightsConfig(autoRefresh: false),
            ),
          ],
          child: const MaterialApp(home: FlightDetailsScreen(icao24: 'abc123')),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.byKey(const ValueKey<String>('flight-follow-toggle'));
      expect(toggle, findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);

      await tester.tap(toggle);
      await tester.pump();
      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
      expect(
        capturedPrefs.getStringList(AppConstants.followedFlightsKey),
        contains('call:egy101'),
      );
    });

    testWidgets('profile screen shows user and saves display name', (
      tester,
    ) async {
      final profileRepo = FakeUserProfileRepository(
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
            sharedPreferencesProvider.overrideWithValue(await _prefs({})),
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepository(user: FakeAuthRepository.testUser),
            ),
            userProfileRepositoryProvider.overrideWithValue(profileRepo),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('test@skywatch.app'), findsOneWidget);
      expect(find.text('password'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Your display name'),
        'Captain Test',
      );
      await tester.tap(find.text('Save name'));
      await tester.pump();
      await tester.pump();

      expect(profileRepo.updates, hasLength(1));
      expect(profileRepo.updates.single.name, 'Captain Test');
      expect(profileRepo.updates.single.uid, 'test-uid');
    });
  });
}
