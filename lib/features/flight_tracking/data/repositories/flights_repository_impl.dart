import 'dart:async';

import '../../domain/entities/bounding_box.dart';
import '../../domain/entities/flights_failure.dart';
import '../../domain/repositories/flights_repository.dart';
import '../datasources/opensky_remote_data_source.dart';

/// [FlightsRepository] with in-memory caching, concurrent-request
/// deduplication, and a minimum interval between network calls per area.
///
/// This keeps anonymous OpenSky credit usage low: navigating between the
/// Live Map and Flights List reuses the same cached response instead of
/// issuing new requests, and forced refreshes are throttled.
class FlightsRepositoryImpl implements FlightsRepository {
  FlightsRepositoryImpl({
    required OpenSkyRemoteDataSource remoteDataSource,
    FlightsConfig config = const FlightsConfig(),
    DateTime Function()? now,
  }) : _remote = remoteDataSource,
       _config = config,
       _now = now ?? DateTime.now;

  final OpenSkyRemoteDataSource _remote;
  final FlightsConfig _config;
  final DateTime Function() _now;

  final Map<String, FlightsResult> _cache = <String, FlightsResult>{};
  final Map<String, DateTime> _lastNetworkCall = <String, DateTime>{};
  final Map<String, Future<FlightsResult>> _inFlight =
      <String, Future<FlightsResult>>{};

  /// Shared OpenSky rate-limit cooldown. Set when the server answers 429
  /// (using its `Retry-After` value); while active, [getFlights] fails fast
  /// with a rate-limit failure and sends **no** network request — for every
  /// area, forced or not. This single instance backs both direct (native)
  /// and proxied (web) transports because both go through this repository.
  DateTime? _cooldownUntil;

  static String _key(BoundingBox? bbox) => bbox?.cacheKey ?? 'global';

  @override
  FlightsResult? getCached(BoundingBox? boundingBox) =>
      _cache[_key(boundingBox)];

  @override
  Future<FlightsResult> getFlights(
    BoundingBox? boundingBox, {
    bool forceRefresh = false,
  }) {
    final key = _key(boundingBox);

    // Deduplicate concurrent identical requests (already on the wire).
    final pending = _inFlight[key];
    if (pending != null) return pending;

    final now = _now();

    // Rate-limit cooldown: never send a new request while active, whatever
    // the trigger (polling, manual refresh, area change, navigation).
    // Expired cooldowns are cleared so requests resume normally.
    final cooldownUntil = _cooldownUntil;
    if (cooldownUntil != null) {
      if (now.isBefore(cooldownUntil)) {
        final remainingMs = cooldownUntil.difference(now).inMilliseconds;
        final remainingSeconds = (remainingMs / 1000).ceil();
        return Future<FlightsResult>.error(
          FlightsFailure.rateLimited(retryAfterSeconds: remainingSeconds),
        );
      }
      _cooldownUntil = null;
    }

    final cached = _cache[key];

    if (cached != null && !forceRefresh) {
      // Freshness is measured from our own fetch time (injected clock),
      // not the server timestamp, keeping tests deterministic.
      final fetchedAt = _lastNetworkCall[key] ?? cached.fetchedAt;
      if (now.difference(fetchedAt) < _config.refreshInterval) {
        return Future.value(cached);
      }
    }

    if (cached != null && forceRefresh) {
      final lastCall = _lastNetworkCall[key];
      if (lastCall != null &&
          now.difference(lastCall) < _config.minRequestInterval) {
        return Future.value(cached);
      }
    }

    final future = _fetch(key, boundingBox);
    _inFlight[key] = future;
    return future;
  }

  Future<FlightsResult> _fetch(String key, BoundingBox? boundingBox) async {
    _lastNetworkCall[key] = _now();
    try {
      final result = await _remote.getFlights(boundingBox);
      final flightsResult = FlightsResult(
        flights: result.flights,
        fetchedAt: result.fetchedAt,
        boundingBox: boundingBox,
      );
      _cache[key] = flightsResult;
      return flightsResult;
    } on FlightsFailure catch (failure) {
      if (failure.code == FlightsFailureCode.rateLimited) {
        final seconds = failure.retryAfterSeconds ?? defaultRetryAfterSeconds;
        _cooldownUntil = _now().add(Duration(seconds: seconds));
      }
      rethrow;
    } finally {
      _inFlight.remove(key);
    }
  }
}
