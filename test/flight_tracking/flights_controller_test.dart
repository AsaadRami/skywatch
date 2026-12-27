import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';
import 'package:skywatch/features/flight_tracking/presentation/providers/flights_providers.dart';

class _RaceRepository implements FlightsRepository {
  Completer<void>? gate;
  bool armGateForEgypt = false;

  FlightsResult _resultFor(BoundingBox? bbox) {
    final isEgypt = bbox == BoundingBox.egypt;
    return FlightsResult(
      flights: <Flight>[Flight(icao24: isEgypt ? 'egypt1' : 'other1')],
      fetchedAt: DateTime.now().toUtc(),
      boundingBox: bbox,
    );
  }

  @override
  Future<FlightsResult> getFlights(
    BoundingBox? boundingBox, {
    bool forceRefresh = false,
  }) async {
    if (armGateForEgypt && boundingBox == BoundingBox.egypt) {
      armGateForEgypt = false;
      await gate?.future;
    }
    return _resultFor(boundingBox);
  }

  @override
  FlightsResult? getCached(BoundingBox? boundingBox) => null;
}

void main() {
  test('slow earlier load cannot overwrite newer area result', () async {
    final repo = _RaceRepository();
    final container = ProviderContainer(
      overrides: [
        flightsRepositoryProvider.overrideWithValue(repo),
        flightsConfigProvider.overrideWithValue(
          const FlightsConfig(autoRefresh: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    final sub = container.listen(flightsProvider, (prev, next) {});
    addTearDown(sub.close);

    // Initial load (Egypt default).
    await container.read(flightsProvider.future);
    expect(
      container.read(flightsProvider).value?.data?.flights.single.icao24,
      'egypt1',
    );

    // Start a slow Egypt refresh, then switch area before it completes.
    repo.gate = Completer<void>();
    repo.armGateForEgypt = true;
    final slowRefresh = container
        .read(flightsProvider.notifier)
        .refresh(forceRefresh: true);

    const other = BoundingBox(lamin: 0, lomin: 0, lamax: 5, lomax: 5);
    container.read(selectedAreaProvider.notifier).setArea(other);

    // Let the area-change refresh publish its result.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(flightsProvider).value?.data?.flights.single.icao24,
      'other1',
    );

    // Now release the slow Egypt load; its stale result must be discarded.
    repo.gate!.complete();
    await slowRefresh;
    await Future<void>.delayed(Duration.zero);

    expect(
      container.read(flightsProvider).value?.data?.flights.single.icao24,
      'other1',
    );
    expect(container.read(flightsProvider).value?.data?.boundingBox, other);
  });

  test('refresh failure keeps stale data and exposes error', () async {
    final repo = _FailingRepository();
    final container = ProviderContainer(
      overrides: [
        flightsRepositoryProvider.overrideWithValue(repo),
        flightsConfigProvider.overrideWithValue(
          const FlightsConfig(autoRefresh: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    final sub = container.listen(flightsProvider, (prev, next) {});
    addTearDown(sub.close);

    await container.read(flightsProvider.future);
    expect(
      container.read(flightsProvider).value?.data?.flights.single.icao24,
      'egypt1',
    );

    repo.failNext = true;
    await container.read(flightsProvider.notifier).refresh(forceRefresh: true);

    final ui = container.read(flightsProvider).value!;
    expect(ui.data?.flights.single.icao24, 'egypt1'); // stale data kept
    expect(ui.error?.code, FlightsFailureCode.network);
    expect(ui.isLoading, isFalse);
  });
}

class _FailingRepository implements FlightsRepository {
  bool failNext = false;

  @override
  Future<FlightsResult> getFlights(
    BoundingBox? boundingBox, {
    bool forceRefresh = false,
  }) async {
    if (failNext) {
      failNext = false;
      throw const FlightsFailure(
        code: FlightsFailureCode.network,
        message: 'Network error. Please check your connection.',
      );
    }
    return FlightsResult(
      flights: const <Flight>[Flight(icao24: 'egypt1')],
      fetchedAt: DateTime.now().toUtc(),
      boundingBox: boundingBox,
    );
  }

  @override
  FlightsResult? getCached(BoundingBox? boundingBox) => null;
}
