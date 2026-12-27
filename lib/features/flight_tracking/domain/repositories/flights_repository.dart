import '../entities/bounding_box.dart';
import '../entities/flights_failure.dart';

/// Configuration for responsible OpenSky API usage.
///
/// Anonymous OpenSky access is credit-limited, so requests are cached,
/// deduplicated, and refreshed on a conservative interval.
class FlightsConfig {
  const FlightsConfig({
    this.refreshInterval = const Duration(seconds: 120),
    this.minRequestInterval = const Duration(seconds: 10),
    this.autoRefresh = true,
    this.webProxyUrlTemplate = 'http://127.0.0.1:3001/opensky-proxy?url={url}',
  });

  /// How long a successful response is considered fresh, and how often the
  /// live screens auto-refresh.
  final Duration refreshInterval;

  /// Minimum spacing between network calls for the same area, even when a
  /// forced refresh is requested.
  final Duration minRequestInterval;

  /// Whether live screens poll automatically.
  final bool autoRefresh;

  /// CORS proxy URL template used on web (`{url}` placeholder), because
  /// OpenSky only allows its own origin in browsers. Defaults to the
  /// LOCAL development proxy (see `tools/local_proxy/`, run with
  /// `node tools/local_proxy/server.js`) — local-development only, not a
  /// production endpoint; the provider only applies it on web — native
  /// platforms always call OpenSky directly. Empty string forces direct
  /// connections everywhere.
  final String? webProxyUrlTemplate;
}

/// Contract for fetching live flights, with caching and rate limiting
/// handled by the implementation.
///
/// Implementations throw [FlightsFailure] on failure (never raw HTTP errors).
abstract class FlightsRepository {
  /// Flights for [boundingBox] (`null` = worldwide OpenSky query).
  ///
  /// Returns the cached result when it is still fresh, unless
  /// [forceRefresh] is true. Concurrent calls for the same area share a
  /// single network request.
  Future<FlightsResult> getFlights(
    BoundingBox? boundingBox, {
    bool forceRefresh = false,
  });

  /// Last successful result for [boundingBox], if any (no network call).
  FlightsResult? getCached(BoundingBox? boundingBox);
}
