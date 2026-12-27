import '../../domain/entities/flight.dart';
import '../../domain/entities/flights_failure.dart';

/// Parses one OpenSky state vector:
///
/// `[icao24, callsign, origin_country, time_position, last_contact,
///   longitude, latitude, baro_altitude, on_ground, velocity, true_track,
///   vertical_rate, ...]`
///
/// Every field may be null except ICAO24; rows without a usable ICAO24 are
/// skipped. Flights without coordinates are kept (they are still listed)
/// but expose `hasPosition == false`.
class OpenSkyStateVectorModel {
  const OpenSkyStateVectorModel._();

  /// Parses the full `/states/all` response body.
  ///
  /// Returns flights plus the server time. Throws [FlightsFailure] with
  /// [FlightsFailureCode.parsing] when the payload shape is unexpected.
  static ({List<Flight> flights, DateTime fetchedAt}) parseResponse(
    Map<String, dynamic> json,
  ) {
    final rawStates = json['states'];
    final flights = <Flight>[];

    if (rawStates != null) {
      if (rawStates is! List) {
        throw const FlightsFailure(
          code: FlightsFailureCode.parsing,
          message: 'Unexpected flight data. Please try again.',
          arabicMessage: 'بيانات رحلات غير متوقعة. حاول مرة أخرى.',
        );
      }
      for (final entry in rawStates) {
        if (entry is! List) continue;
        final flight = fromVector(entry);
        if (flight != null) flights.add(flight);
      }
    }

    final time = json['time'];
    final fetchedAt = time is num
        ? DateTime.fromMillisecondsSinceEpoch(
            (time * 1000).round(),
            isUtc: true,
          )
        : DateTime.now().toUtc();

    return (flights: flights, fetchedAt: fetchedAt);
  }

  /// Parses a single state-vector row; returns `null` when the row has no
  /// usable ICAO24.
  static Flight? fromVector(List<dynamic> vector) {
    if (vector.isEmpty) return null;

    final icaoRaw = vector[0];
    if (icaoRaw is! String || icaoRaw.trim().isEmpty) return null;

    String? stringAt(int index) {
      if (index >= vector.length) return null;
      final value = vector[index];
      return value is String ? value : null;
    }

    double? doubleAt(int index) {
      if (index >= vector.length) return null;
      final value = vector[index];
      return value is num ? value.toDouble() : null;
    }

    DateTime? timeAt(int index) {
      final seconds = doubleAt(index);
      if (seconds == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(
        (seconds * 1000).round(),
        isUtc: true,
      );
    }

    final callsignRaw = stringAt(1)?.trim();

    return Flight(
      icao24: icaoRaw.trim().toLowerCase(),
      callsign: (callsignRaw == null || callsignRaw.isEmpty)
          ? null
          : callsignRaw,
      originCountry: stringAt(2),
      timePosition: timeAt(3),
      lastContact: timeAt(4),
      longitude: doubleAt(5),
      latitude: doubleAt(6),
      baroAltitude: doubleAt(7),
      onGround: vector.length > 8 && vector[8] == true,
      velocity: doubleAt(9),
      heading: doubleAt(10),
      verticalRate: doubleAt(11),
    );
  }
}
