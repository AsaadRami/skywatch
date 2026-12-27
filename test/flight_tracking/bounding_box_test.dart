import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flight.dart';

void main() {
  group('BoundingBox.tryCreate', () {
    test('accepts the Egypt default', () {
      expect(BoundingBox.egypt.lamin, lessThan(BoundingBox.egypt.lamax));
      expect(BoundingBox.egypt.lomin, lessThan(BoundingBox.egypt.lomax));

      final box = BoundingBox.tryCreate(
        lamin: 22,
        lomin: 24.5,
        lamax: 32,
        lomax: 36,
      );
      expect(box, isNotNull);
      expect(box, BoundingBox.egypt);
    });

    test('rejects inverted latitude', () {
      expect(
        BoundingBox.tryCreate(lamin: 32, lomin: 24, lamax: 22, lomax: 36),
        isNull,
      );
    });

    test('rejects equal bounds', () {
      expect(
        BoundingBox.tryCreate(lamin: 22, lomin: 24, lamax: 22, lomax: 36),
        isNull,
      );
      expect(
        BoundingBox.tryCreate(lamin: 22, lomin: 36, lamax: 32, lomax: 36),
        isNull,
      );
    });

    test('rejects out-of-range values', () {
      expect(
        BoundingBox.tryCreate(lamin: -91, lomin: 0, lamax: 0, lomax: 10),
        isNull,
      );
      expect(
        BoundingBox.tryCreate(lamin: 0, lomin: 0, lamax: 91, lomax: 10),
        isNull,
      );
      expect(
        BoundingBox.tryCreate(lamin: 0, lomin: -181, lamax: 10, lomax: 0),
        isNull,
      );
      expect(
        BoundingBox.tryCreate(lamin: 0, lomin: 0, lamax: 10, lomax: 181),
        isNull,
      );
    });
  });

  group('BoundingBox.around', () {
    test('centers a box on the given point', () {
      final box = BoundingBox.around(
        centerLat: 27,
        centerLon: 30,
        latSpan: 6,
        lonSpan: 6,
      );
      expect(box, isNotNull);
      expect(box!.centerLat, closeTo(27, 1e-9));
      expect(box.centerLon, closeTo(30, 1e-9));
      expect(box.latSpan, closeTo(6, 1e-9));
    });

    test('clamps near the poles instead of overflowing', () {
      final box = BoundingBox.around(
        centerLat: 89,
        centerLon: 179,
        latSpan: 6,
        lonSpan: 6,
      );
      expect(box, isNotNull);
      expect(box!.lamax, lessThanOrEqualTo(90));
      expect(box.lomax, lessThanOrEqualTo(180));
      expect(box.lamin, lessThan(box.lamax));
    });

    test('rejects invalid centers and spans', () {
      expect(
        BoundingBox.around(centerLat: 91, centerLon: 0, latSpan: 2, lonSpan: 2),
        isNull,
      );
      expect(
        BoundingBox.around(centerLat: 0, centerLon: 0, latSpan: 0, lonSpan: 2),
        isNull,
      );
    });
  });

  test('toQueryParameters uses OpenSky parameter names', () {
    final params = BoundingBox.egypt.toQueryParameters();
    expect(
      params.keys,
      containsAll(<String>['lamin', 'lomin', 'lamax', 'lomax']),
    );
    expect(params['lamin'], '22.0');
    expect(params['lomax'], '36.0');
  });

  group('filterFlights (search)', () {
    const flights = <Flight>[
      Flight(icao24: 'abc123', callsign: 'EGY101', originCountry: 'Egypt'),
      Flight(icao24: 'def456', originCountry: 'Egypt'),
      Flight(icao24: 'ghi789', callsign: 'MSR202', originCountry: 'Egypt'),
    ];

    test('empty query returns all', () {
      expect(filterFlights(flights, ''), hasLength(3));
      expect(filterFlights(flights, '   '), hasLength(3));
    });

    test('searches callsign case-insensitively', () {
      expect(filterFlights(flights, 'egy'), hasLength(1));
      expect(filterFlights(flights, 'msr202').single.icao24, 'ghi789');
    });

    test('searches ICAO24 and falls back for null callsign', () {
      expect(filterFlights(flights, 'DEF4').single.icao24, 'def456');
    });

    test('no match returns empty', () {
      expect(filterFlights(flights, 'zzz'), isEmpty);
    });
  });
}
