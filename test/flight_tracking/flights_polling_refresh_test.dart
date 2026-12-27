import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/authentication/presentation/providers/auth_providers.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/flights_providers.dart';
import 'package:skywatch/features/flight_tracking/presentation/screens/live_map_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_flights_repository.dart';
import '../fakes/fake_user_profile_repository.dart';

ProviderContainer _container(
  FlightsRepository repo, {
  bool autoRefresh = false,
}) {
  return ProviderContainer(
    overrides: [
      flightsRepositoryProvider.overrideWithValue(repo),
      flightsConfigProvider.overrideWithValue(
        FlightsConfig(
          refreshInterval: const Duration(seconds: 5),
          autoRefresh: autoRefresh,
        ),
      ),
      authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      userProfileRepositoryProvider.overrideWithValue(
        FakeUserProfileRepository(),
      ),
    ],
  );
}

/// Repository returning a scripted queue of results (for update/removal tests).
class _ScriptedRepository implements FlightsRepository {
  _ScriptedRepository(this._results);

  final List<FlightsResult> _results;
  int _index = 0;
  int calls = 0;

  @override
  Future<FlightsResult> getFlights(
    BoundingBox? boundingBox, {
    bool forceRefresh = false,
  }) async {
    calls++;
    final result = _index < _results.length
        ? _results[_index++]
        : _results.last;
    return result;
  }

  @override
  FlightsResult? getCached(BoundingBox? boundingBox) => null;
}

FlightsResult _result(List<Flight> flights) => FlightsResult(
  flights: flights,
  fetchedAt: DateTime.now().toUtc(),
  boundingBox: BoundingBox.egypt,
);

void main() {
  group('manual refresh', () {
    test('force refresh triggers a new repository request', () async {
      final repo = FakeFlightsRepository();
      final container = _container(repo);
      addTearDown(container.dispose);
      final sub = container.listen(flightsProvider, (prev, next) {});
      addTearDown(sub.close);

      await container.read(flightsProvider.future);
      expect(repo.callCount, 1);

      await container
          .read(flightsProvider.notifier)
          .refresh(forceRefresh: true);
      expect(repo.callCount, 2);
    });

    test('non-force refresh while refreshing is deduplicated', () async {
      final gate = Completer<void>();
      final repo = FakeFlightsRepository();
      final container = _container(repo);
      addTearDown(container.dispose);
      final sub = container.listen(flightsProvider, (prev, next) {});
      addTearDown(sub.close);

      await container.read(flightsProvider.future);
      expect(repo.callCount, 1);

      // Arm the gate only now (after the initial load completed).
      repo.gate = gate;

      // Start a gated forced refresh (in-flight, isLoading=true), then issue
      // a non-force refresh: it must be dropped, not hit the repository.
      final forced = container
          .read(flightsProvider.notifier)
          .refresh(forceRefresh: true);
      await container.read(flightsProvider.notifier).refresh();
      expect(repo.callCount, 2);

      gate.complete();
      await forced;
      expect(repo.callCount, 2);
    });
  });

  group('aircraft replacement (positions update, removals disappear)', () {
    test(
      'state exactly mirrors the latest response — no stale/dupe aircraft',
      () async {
        final repo = _ScriptedRepository(<FlightsResult>[
          _result(const <Flight>[
            Flight(icao24: 'abc123', latitude: 27, longitude: 30),
            Flight(icao24: 'def456', latitude: 29, longitude: 31),
          ]),
          _result(const <Flight>[
            Flight(icao24: 'abc123', latitude: 28, longitude: 31.5),
            Flight(icao24: 'ghi789', latitude: 26, longitude: 29),
          ]),
        ]);
        final container = _container(repo);
        addTearDown(container.dispose);
        final sub = container.listen(flightsProvider, (prev, next) {});
        addTearDown(sub.close);

        await container.read(flightsProvider.future);
        var flights = container.read(flightsProvider).value!.data!.flights;
        expect(
          flights.map((f) => f.icao24),
          containsAll(<String>['abc123', 'def456']),
        );

        await container
            .read(flightsProvider.notifier)
            .refresh(forceRefresh: true);

        flights = container.read(flightsProvider).value!.data!.flights;
        expect(flights, hasLength(2));
        expect(flights.map((f) => f.icao24), isNot(contains('def456')));
        final updated = flights.firstWhere((f) => f.icao24 == 'abc123');
        expect(updated.latitude, 28);
        expect(updated.longitude, 31.5);
        // No duplicates.
        expect(flights.map((f) => f.icao24).toSet(), hasLength(2));
      },
    );
  });

  group('automatic polling (fake timers)', () {
    testWidgets('polls at the configured interval', (tester) async {
      final repo = FakeFlightsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flightsRepositoryProvider.overrideWithValue(repo),
            flightsConfigProvider.overrideWithValue(
              const FlightsConfig(
                refreshInterval: Duration(seconds: 5),
                autoRefresh: true,
              ),
            ),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            userProfileRepositoryProvider.overrideWithValue(
              FakeUserProfileRepository(),
            ),
          ],
          child: const MaterialApp(home: LiveMapScreen()),
        ),
      );

      // Initial load.
      await tester.pump();
      await tester.pump();
      expect(repo.callCount, 1);

      // No poll before the interval elapses.
      await tester.pump(const Duration(seconds: 4));
      expect(repo.callCount, 1);

      // First poll at 5s.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(repo.callCount, 2);

      // Second poll at 10s.
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(repo.callCount, 3);
    });
  });

  group('Live Map refresh button', () {
    testWidgets('loading state disables button; tap after load refetches', (
      tester,
    ) async {
      final gate = Completer<void>();
      final repo = FakeFlightsRepository(gate: gate);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flightsRepositoryProvider.overrideWithValue(repo),
            flightsConfigProvider.overrideWithValue(
              const FlightsConfig(autoRefresh: false),
            ),
            authRepositoryProvider.overrideWithValue(
              FakeAuthRepository(user: FakeAuthRepository.testUser),
            ),
            userProfileRepositoryProvider.overrideWithValue(
              FakeUserProfileRepository(),
            ),
          ],
          child: const MaterialApp(home: LiveMapScreen()),
        ),
      );
      await tester.pump();

      // While gated (loading): button disabled + spinner icon + loading text.
      final button = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('live-map-refresh')),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Loading flights…'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('live-map-refresh')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      gate.complete();
      await tester.pumpAndSettle();

      final settledButton = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('live-map-refresh')),
      );
      expect(settledButton.onPressed, isNotNull);
      expect(repo.callCount, 1);

      // Tap refresh -> new repository request.
      await tester.tap(find.byKey(const ValueKey<String>('live-map-refresh')));
      await tester.pump();
      await tester.pump();
      expect(repo.callCount, 2);
    });
  });
}
