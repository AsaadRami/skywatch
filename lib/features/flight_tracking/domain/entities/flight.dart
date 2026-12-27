/// A single aircraft tracked via the OpenSky Network states/all API.
///
/// Only fields OpenSky actually provides are modeled. Airline, departure /
/// arrival airports, and route information are intentionally absent because
/// OpenSky does not supply them.
class Flight {
  const Flight({
    required this.icao24,
    this.callsign,
    this.originCountry,
    this.longitude,
    this.latitude,
    this.baroAltitude,
    this.velocity,
    this.heading,
    this.verticalRate,
    this.onGround = false,
    this.lastContact,
    this.timePosition,
  });

  /// Unique ICAO 24-bit aircraft address (lowercase hex from the API).
  final String icao24;

  /// Flight callsign, trimmed; `null` when OpenSky does not provide one.
  final String? callsign;

  /// Country the aircraft is registered in, when known.
  final String? originCountry;

  /// Longitude in degrees, when a position is available.
  final double? longitude;

  /// Latitude in degrees, when a position is available.
  final double? latitude;

  /// Barometric altitude in metres, when available.
  final double? baroAltitude;

  /// Ground speed in metres per second, when available.
  final double? velocity;

  /// True track / heading in degrees (0 = north), when available.
  final double? heading;

  /// Vertical rate in metres per second, when available.
  final double? verticalRate;

  /// Whether the aircraft was reported on the ground.
  final bool onGround;

  /// Last contact timestamp reported by a receiver, when available.
  final DateTime? lastContact;

  /// Last position update timestamp, when available.
  final DateTime? timePosition;

  /// Best available "last update" instant.
  DateTime? get lastUpdate => lastContact ?? timePosition;

  /// Whether this flight can be placed on a map.
  bool get hasPosition => latitude != null && longitude != null;

  /// Callsign when present, otherwise the ICAO24 address.
  String get displayName {
    final call = callsign?.trim();
    if (call != null && call.isNotEmpty) return call;
    return icao24.toUpperCase();
  }

  /// Velocity converted to km/h, when available.
  double? get velocityKmh => velocity == null ? null : velocity! * 3.6;

  Flight copyWith({
    String? callsign,
    String? originCountry,
    double? longitude,
    double? latitude,
    double? baroAltitude,
    double? velocity,
    double? heading,
    double? verticalRate,
    bool? onGround,
    DateTime? lastContact,
    DateTime? timePosition,
  }) {
    return Flight(
      icao24: icao24,
      callsign: callsign ?? this.callsign,
      originCountry: originCountry ?? this.originCountry,
      longitude: longitude ?? this.longitude,
      latitude: latitude ?? this.latitude,
      baroAltitude: baroAltitude ?? this.baroAltitude,
      velocity: velocity ?? this.velocity,
      heading: heading ?? this.heading,
      verticalRate: verticalRate ?? this.verticalRate,
      onGround: onGround ?? this.onGround,
      lastContact: lastContact ?? this.lastContact,
      timePosition: timePosition ?? this.timePosition,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Flight && other.icao24 == icao24 && other.callsign == callsign;

  @override
  int get hashCode => Object.hash(icao24, callsign);

  @override
  String toString() =>
      'Flight(icao24: $icao24, callsign: $callsign, '
      'lat: $latitude, lon: $longitude, onGround: $onGround)';
}

/// Case-insensitive search across callsign and ICAO24.
///
/// Returns all flights when [query] is empty/blank.
List<Flight> filterFlights(List<Flight> flights, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return flights;
  return flights.where((flight) {
    final callsign = flight.callsign?.toLowerCase() ?? '';
    return callsign.contains(q) ||
        flight.icao24.toLowerCase().contains(q) ||
        flight.displayName.toLowerCase().contains(q);
  }).toList();
}
