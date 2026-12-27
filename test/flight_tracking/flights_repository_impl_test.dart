import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/flight_tracking/data/datasources/opensky_remote_data_source.dart';
import 'package:skywatch/features/flight_tracking/data/repositories/flights_repository_impl.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';

class _FakeRemote extends OpenSkyRemoteDataSource {
  _FakeRemote() : super(dio: null);

  int calls = 0;
  Completer<void>? gate;
  FlightsFailure? failureToThrow;

  static List<Flight> sample() => const <Flight>[
    Flight(icao24: 'abc123', callsign: 'EGY101', latitude: 27, longitude: 30),
  ];

  @override
  Future<({List<Flight> flights, DateTime fetchedAt})> getFlights(
    BoundingBox? boundingBox,
  ) async {
    calls++;
    final gate = this.gate;
    if (gate != null) await gate.future;
    final failure = failureToThrow;
    if (failure != null) throw failure;
    return (flights: sample(), fetchedAt: DateTime.now().toUtc());
  }
}

FlightsRepositoryImpl _repo(_FakeRemote remote, {DateTime Function()? now}) {
  return FlightsRepositoryImpl(
    remoteDataSource: remote,
    config: const FlightsConfig(
      refreshInterval: Duration(minutes: 2),
      minRequestInterval: Duration(seconds: 10),
    ),
    now: now,
  );
}

void main() {
  test(
    'second call within freshness window uses cache (1 network call)',
    () async {
      final remote = _FakeRemote();
      final repo = _repo(remote);

      final first = await repo.getFlights(BoundingBox.egypt);
      final second = await repo.getFlights(BoundingBox.egypt);

      expect(remote.calls, 1);
      expect(second.flights, first.flights);
      expect(repo.getCached(BoundingBox.egypt), isNotNull);
    },
  );

  test('different areas fetch separately', () async {
    final remote = _FakeRemote();
    final repo = _repo(remote);
    const other = BoundingBox(lamin: 0, lomin: 0, lamax: 5, lomax: 5);

    await repo.getFlights(BoundingBox.egypt);
    await repo.getFlights(other);
    await repo.getFlights(null);

    expect(remote.calls, 3);
  });

  test('concurrent identical requests are deduplicated', () async {
    final remote = _FakeRemote()..gate = Completer<void>();
    final repo = _repo(remote);

    final a = repo.getFlights(BoundingBox.egypt);
    final b = repo.getFlights(BoundingBox.egypt);
    remote.gate!.complete();
    final results = await Future.wait(<Future<FlightsResult>>[a, b]);

    expect(remote.calls, 1);
    expect(results[0].flights.single.icao24, 'abc123');
    expect(results[1].flights.single.icao24, 'abc123');
  });

  test(
    'forced refresh within min interval returns cache (throttled)',
    () async {
      var now = DateTime(2026, 1, 1, 12);
      final remote = _FakeRemote();
      final repo = _repo(remote, now: () => now);

      await repo.getFlights(BoundingBox.egypt);
      expect(remote.calls, 1);

      // 2s later: forced refresh must be throttled by minRequestInterval (10s).
      now = now.add(const Duration(seconds: 2));
      await repo.getFlights(BoundingBox.egypt, forceRefresh: true);
      expect(remote.calls, 1);

      // 15s later: forced refresh goes through.
      now = now.add(const Duration(seconds: 15));
      await repo.getFlights(BoundingBox.egypt, forceRefresh: true);
      expect(remote.calls, 2);
    },
  );

  test('stale cache is refetched when not forced', () async {
    var now = DateTime(2026, 1, 1, 12);
    final remote = _FakeRemote();
    final repo = _repo(remote, now: () => now);

    await repo.getFlights(BoundingBox.egypt);
    now = now.add(const Duration(minutes: 3)); // > refreshInterval
    await repo.getFlights(BoundingBox.egypt);

    expect(remote.calls, 2);
  });

  test(
    'remote failure propagates as FlightsFailure and does not poison cache',
    () async {
      final remote = _FakeRemote()
        ..failureToThrow = const FlightsFailure(
          code: FlightsFailureCode.serverError,
          message: 'server error',
        );
      final repo = _repo(remote);

      await expectLater(
        repo.getFlights(BoundingBox.egypt),
        throwsA(
          isA<FlightsFailure>().having(
            (f) => f.code,
            'code',
            FlightsFailureCode.serverError,
          ),
        ),
      );
      expect(repo.getCached(BoundingBox.egypt), isNull);

      remote.failureToThrow = null;
      final ok = await repo.getFlights(BoundingBox.egypt);
      expect(ok.flights.single.icao24, 'abc123');
    },
  );

  test('default config points web proxy at the local dev proxy', () {
    expect(
      const FlightsConfig().webProxyUrlTemplate,
      'http://127.0.0.1:3001/opensky-proxy?url={url}',
    );
    expect(const FlightsConfig().refreshInterval, const Duration(seconds: 120));
  });

  group('HTTP 429 cooldown', () {
    test(
      'blocks all network requests until cooldown expires, then resumes',
      () async {
        var now = DateTime(2026, 1, 1, 12);
        final remote = _FakeRemote()
          ..failureToThrow = FlightsFailure.rateLimited(retryAfterSeconds: 120);
        final repo = _repo(remote, now: () => now);
        const other = BoundingBox(lamin: 0, lomin: 0, lamax: 5, lomax: 5);

        // 1) First request hits the wire and learns the cooldown (120s).
        await expectLater(
          repo.getFlights(BoundingBox.egypt),
          throwsA(
            isA<FlightsFailure>().having(
              (f) => f.code,
              'code',
              FlightsFailureCode.rateLimited,
            ),
          ),
        );
        expect(remote.calls, 1);

        // 2) During cooldown: same area, forced refresh, and a different area
        //    (area change) are all blocked WITHOUT any network call.
        now = now.add(const Duration(seconds: 30));
        await expectLater(
          repo.getFlights(BoundingBox.egypt),
          throwsA(
            isA<FlightsFailure>()
                .having((f) => f.code, 'code', FlightsFailureCode.rateLimited)
                .having((f) => f.retryAfterSeconds, 'remaining', 90),
          ),
        );
        await expectLater(
          repo.getFlights(BoundingBox.egypt, forceRefresh: true),
          throwsA(isA<FlightsFailure>()),
        );
        await expectLater(
          repo.getFlights(other, forceRefresh: true),
          throwsA(isA<FlightsFailure>()),
        );
        expect(remote.calls, 1);

        // 3) After expiry the cooldown clears and requests flow again.
        remote.failureToThrow = null;
        now = now.add(const Duration(seconds: 91));
        final result = await repo.getFlights(BoundingBox.egypt);
        expect(result.flights.single.icao24, 'abc123');
        expect(remote.calls, 2);
      },
    );

    test('cooldown does not permanently block after expiry', () async {
      var now = DateTime(2026, 1, 1, 12);
      final remote = _FakeRemote()
        ..failureToThrow = FlightsFailure.rateLimited(retryAfterSeconds: 60);
      final repo = _repo(remote, now: () => now);

      await expectLater(repo.getFlights(null), throwsA(isA<FlightsFailure>()));
      expect(remote.calls, 1);

      now = now.add(const Duration(seconds: 61));
      remote.failureToThrow = null;
      await repo.getFlights(null);
      expect(remote.calls, 2);
    });
  });
}
