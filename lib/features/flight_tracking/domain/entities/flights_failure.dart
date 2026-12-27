import 'bounding_box.dart';
import 'flight.dart';

/// Result of a successful flights fetch: the aircraft plus when the data
/// was retrieved (OpenSky server time, falling back to local time).
class FlightsResult {
  const FlightsResult({
    required this.flights,
    required this.fetchedAt,
    this.boundingBox,
  });

  final List<Flight> flights;
  final DateTime fetchedAt;
  final BoundingBox? boundingBox;

  /// Flights that can be drawn on a map (have coordinates).
  List<Flight> get flightsWithPosition =>
      flights.where((f) => f.hasPosition).toList();
}

/// Stable, user-facing flight-fetch failure. Raw HTTP/Dio exceptions are
/// never surfaced to users.
class FlightsFailure implements Exception {
  const FlightsFailure({
    required this.code,
    required this.message,
    this.arabicMessage,
    this.retryAfterSeconds,
  });

  /// Builds a rate-limit failure carrying the server-provided cooldown
  /// (or the conservative fallback) so callers/UI can respect it.
  factory FlightsFailure.rateLimited({required int retryAfterSeconds}) {
    final seconds = retryAfterSeconds > 0
        ? retryAfterSeconds
        : defaultRetryAfterSeconds;
    final wait = formatRetryAfter(seconds);
    return FlightsFailure(
      code: FlightsFailureCode.rateLimited,
      message: 'Live data is temporarily rate-limited. Try again in $wait.',
      arabicMessage:
          'تم الحد مؤقتًا من طلبات البيانات المباشرة. حاول مرة أخرى بعد $wait.',
      retryAfterSeconds: seconds,
    );
  }

  final FlightsFailureCode code;
  final String message;
  final String? arabicMessage;

  /// Server-provided cooldown in seconds for [FlightsFailureCode.rateLimited]
  /// (already defaulted when constructed via [FlightsFailure.rateLimited]).
  final int? retryAfterSeconds;

  String localizedMessage(String localeLanguageCode) {
    if (localeLanguageCode.toLowerCase().startsWith('ar') &&
        (arabicMessage?.trim().isNotEmpty ?? false)) {
      return arabicMessage!;
    }
    return message;
  }

  @override
  String toString() => 'FlightsFailure(code: $code, message: $message)';
}

enum FlightsFailureCode { network, rateLimited, serverError, parsing, unknown }

/// Conservative cooldown applied when OpenSky's
/// `X-Rate-Limit-Retry-After-Seconds` header is missing or invalid (15 min).
const int defaultRetryAfterSeconds = 900;

/// Formats a cooldown duration compactly, e.g. `45s`, `12m`, `20h 24m`.
String formatRetryAfter(int seconds) {
  if (seconds < 60) return '${seconds}s';
  if (seconds < 3600) return '${seconds ~/ 60}m';
  return '${seconds ~/ 3600}h ${(seconds % 3600) ~/ 60}m';
}

const FlightsFailure unknownFlightsFailure = FlightsFailure(
  code: FlightsFailureCode.unknown,
  message: 'Could not load flights. Please try again.',
  arabicMessage: 'تعذر تحميل الرحلات. حاول مرة أخرى.',
);
