import 'dart:async';

import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';
import 'package:skywatch/features/flight_tracking/domain/repositories/flights_repository.dart';

/// Test fake [FlightsRepository] with controlled sample data.
/// Production code never uses this.
class FakeFlightsRepository implements FlightsRepository {
  FakeFlightsRepository({this.result, this.failure, this.gate});

  FlightsResult? result;
  FlightsFailure? failure;

  /// When set, [getFlights] awaits this completer (loading-state tests).
  Completer<void>? gate;

  int callCount = 0;
  BoundingBox? lastBoundingBox;
  final List<bool> forceFlags = <bool>[];

  static List<Flight> sampleFlights() {
    final now = DateTime.now().toUtc();
    return <Flight>[
      Flight(
        icao24: 'abc123',
        callsign: 'EGY101',
        originCountry: 'Egypt',
        latitude: 27.16,
        longitude: 30.29,
        baroAltitude: 10668,
        velocity: 250,
        heading: 128,
        onGround: false,
        lastContact: now.subtract(const Duration(seconds: 30)),
      ),
      Flight(
        icao24: 'def456',
        callsign: null,
        originCountry: 'Egypt',
        latitude: 29.0,
        longitude: 31.0,
        baroAltitude: null,
        velocity: null,
        heading: null,
        onGround: true,
      ),
      Flight(
        icao24: 'ghi789',
        callsign: 'MSR202',
        originCountry: 'Egypt',
        latitude: null,
        longitude: null,
        baroAltitude: 9000,
        velocity: 240,
        heading: 45,
        onGround: false,
      ),
    ];
  }

  static FlightsResult sampleResult() {
    return FlightsResult(
      flights: sampleFlights(),
      fetchedAt: DateTime.now().toUtc(),
      boundingBox: BoundingBox.egypt,
    );
  }

  @override
  Future<FlightsResult> getFlights(
    BoundingBox? boundingBox, {
    bool forceRefresh = false,
  }) async {
    callCount++;
    lastBoundingBox = boundingBox;
    forceFlags.add(forceRefresh);
    final gate = this.gate;
    if (gate != null) await gate.future;
    final failure = this.failure;
    if (failure != null) throw failure;
    return result ?? sampleResult();
  }

  @override
  FlightsResult? getCached(BoundingBox? boundingBox) => result;
}
