import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/flight_tracking/data/models/opensky_state_vector_model.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';

void main() {
  group('OpenSkyStateVectorModel.fromVector', () {
    test('parses a full state vector', () {
      final flight = OpenSkyStateVectorModel.fromVector(<dynamic>[
        'abc123', // icao24
        'EGY101  ', // callsign (padded)
        'Egypt', // origin
        1700000000, // time_position
        1700000010, // last_contact
        30.29, // longitude
        27.16, // latitude
        10668.0, // baro altitude
        false, // on_ground
        250.5, // velocity
        128.0, // true track
        -2.5, // vertical rate
      ]);

      expect(flight, isNotNull);
      expect(flight!.icao24, 'abc123');
      expect(flight.callsign, 'EGY101'); // trimmed
      expect(flight.originCountry, 'Egypt');
      expect(flight.longitude, 30.29);
      expect(flight.latitude, 27.16);
      expect(flight.baroAltitude, 10668.0);
      expect(flight.onGround, isFalse);
      expect(flight.velocity, 250.5);
      expect(flight.heading, 128.0);
      expect(flight.verticalRate, -2.5);
      expect(flight.hasPosition, isTrue);
      expect(flight.displayName, 'EGY101');
      expect(
        flight.lastContact,
        DateTime.fromMillisecondsSinceEpoch(1700000010000, isUtc: true),
      );
    });

    test('handles null callsign, position, and numeric fields', () {
      final flight = OpenSkyStateVectorModel.fromVector(<dynamic>[
        'def456',
        null,
        'Egypt',
        null,
        null,
        null,
        null,
        null,
        true,
        null,
        null,
        null,
      ]);

      expect(flight, isNotNull);
      expect(flight!.callsign, isNull);
      expect(flight.displayName, 'DEF456'); // ICAO24 fallback
      expect(flight.latitude, isNull);
      expect(flight.longitude, isNull);
      expect(flight.hasPosition, isFalse);
      expect(flight.baroAltitude, isNull);
      expect(flight.velocity, isNull);
      expect(flight.heading, isNull);
      expect(flight.onGround, isTrue);
      expect(flight.lastUpdate, isNull);
    });

    test('empty/blank callsign becomes null', () {
      final flight = OpenSkyStateVectorModel.fromVector(<dynamic>[
        'abc123',
        '   ',
        'Egypt',
        null,
        null,
        1.0,
        2.0,
        null,
        false,
        null,
        null,
        null,
      ]);
      expect(flight!.callsign, isNull);
    });

    test('row without ICAO24 is skipped (null)', () {
      expect(OpenSkyStateVectorModel.fromVector(<dynamic>[]), isNull);
      expect(OpenSkyStateVectorModel.fromVector(<dynamic>[null, 'X']), isNull);
      expect(OpenSkyStateVectorModel.fromVector(<dynamic>['  ', 'X']), isNull);
    });

    test('short rows do not throw', () {
      final flight = OpenSkyStateVectorModel.fromVector(<dynamic>['abc123']);
      expect(flight, isNotNull);
      expect(flight!.originCountry, isNull);
      expect(flight.onGround, isFalse);
    });
  });

  group('OpenSkyStateVectorModel.parseResponse', () {
    test('parses states and server time', () {
      final parsed = OpenSkyStateVectorModel.parseResponse(<String, dynamic>{
        'time': 1700000200,
        'states': <dynamic>[
          <dynamic>[
            'abc123',
            'EGY101',
            'Egypt',
            null,
            null,
            30.0,
            27.0,
            null,
            false,
            null,
            null,
            null,
          ],
          'not-a-list',
          <dynamic>[null, 'BAD', 'Nowhere'],
        ],
      });

      expect(parsed.flights, hasLength(1));
      expect(parsed.flights.first.icao24, 'abc123');
      expect(
        parsed.fetchedAt,
        DateTime.fromMillisecondsSinceEpoch(1700000200000, isUtc: true),
      );
    });

    test('null states yields an empty list', () {
      final parsed = OpenSkyStateVectorModel.parseResponse(<String, dynamic>{
        'time': 1700000200,
        'states': null,
      });
      expect(parsed.flights, isEmpty);
    });

    test('missing states yields an empty list', () {
      final parsed = OpenSkyStateVectorModel.parseResponse(<String, dynamic>{
        'time': 1700000200,
      });
      expect(parsed.flights, isEmpty);
    });

    test('non-list states throws a parsing FlightsFailure', () {
      expect(
        () => OpenSkyStateVectorModel.parseResponse(<String, dynamic>{
          'states': 'oops',
        }),
        throwsA(
          isA<FlightsFailure>().having(
            (f) => f.code,
            'code',
            FlightsFailureCode.parsing,
          ),
        ),
      );
    });
  });
}
