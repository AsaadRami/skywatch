import 'flight.dart';

/// Aggregated statistics computed from one flights snapshot.
///
/// Pure derivation from the current OpenSky response for the selected area
/// (no extra API calls, no invented data).
class FlightsStatistics {
  const FlightsStatistics({
    required this.total,
    required this.airborne,
    required this.onGround,
    required this.withPosition,
    required this.topCountries,
    this.averageAltitudeMeters,
    this.averageSpeedKmh,
    this.maxSpeedKmh,
  });

  /// Total flights in the snapshot.
  final int total;

  /// Flights reported airborne.
  final int airborne;

  /// Flights reported on the ground.
  final int onGround;

  /// Flights with usable coordinates.
  final int withPosition;

  /// Origin-country counts, descending by count.
  final List<({String country, int count})> topCountries;

  /// Mean barometric altitude of flights reporting one, if any.
  final double? averageAltitudeMeters;

  /// Mean speed (km/h) of flights reporting velocity, if any.
  final double? averageSpeedKmh;

  /// Highest reported speed (km/h), if any.
  final double? maxSpeedKmh;

  static const FlightsStatistics empty = FlightsStatistics(
    total: 0,
    airborne: 0,
    onGround: 0,
    withPosition: 0,
    topCountries: <({String country, int count})>[],
  );
}

/// Computes [FlightsStatistics] from [flights], ignoring null fields.
FlightsStatistics computeFlightsStatistics(List<Flight> flights) {
  if (flights.isEmpty) return FlightsStatistics.empty;

  var airborne = 0;
  var onGround = 0;
  var withPosition = 0;
  final countryCounts = <String, int>{};
  var altitudeSum = 0.0;
  var altitudeCount = 0;
  var speedSumKmh = 0.0;
  var speedCount = 0;
  double? maxSpeedKmh;

  for (final flight in flights) {
    if (flight.onGround) {
      onGround++;
    } else {
      airborne++;
    }
    if (flight.hasPosition) withPosition++;

    final country = flight.originCountry?.trim();
    if (country != null && country.isNotEmpty) {
      countryCounts[country] = (countryCounts[country] ?? 0) + 1;
    }

    final altitude = flight.baroAltitude;
    if (altitude != null) {
      altitudeSum += altitude;
      altitudeCount++;
    }
    final speedKmh = flight.velocityKmh;
    if (speedKmh != null) {
      speedSumKmh += speedKmh;
      speedCount++;
      if (maxSpeedKmh == null || speedKmh > maxSpeedKmh) {
        maxSpeedKmh = speedKmh;
      }
    }
  }

  final sortedCountries = countryCounts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return FlightsStatistics(
    total: flights.length,
    airborne: airborne,
    onGround: onGround,
    withPosition: withPosition,
    topCountries: sortedCountries
        .map((e) => (country: e.key, count: e.value))
        .toList(),
    averageAltitudeMeters: altitudeCount == 0
        ? null
        : altitudeSum / altitudeCount,
    averageSpeedKmh: speedCount == 0 ? null : speedSumKmh / speedCount,
    maxSpeedKmh: maxSpeedKmh,
  );
}
