import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skywatch/features/flight_tracking/data/datasources/opensky_remote_data_source.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/bounding_box.dart';
import 'package:skywatch/features/flight_tracking/domain/entities/flights_failure.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({
    this.body = '',
    this.statusCode = 200,
    this.failuresBeforeSuccess = 0,
    this.headers = const <String, List<String>>{
      'content-type': <String>['application/json'],
    },
  });

  final String body;
  final int statusCode;
  final Map<String, List<String>> headers;
  int failuresBeforeSuccess;
  int calls = 0;
  String? lastPath;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    lastPath = options.uri.toString();
    if (failuresBeforeSuccess > 0) {
      failuresBeforeSuccess--;
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'simulated connection failure',
      );
    }
    return ResponseBody.fromString(body, statusCode, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

const _egyptJson =
    '{"time":1700000200,"states":[["abc123","EGY101","Egypt",null,null,30.29,27.16,10668,false,250,128,null]]}';

void main() {
  group('resolveUrl', () {
    test('direct URL on non-web / forced direct', () {
      final ds = OpenSkyRemoteDataSource(proxyUrlTemplate: '');
      final url = ds.resolveUrl(BoundingBox.egypt);
      expect(url, startsWith('https://opensky-network.org/api/states/all?'));
      expect(url, contains('lamin=22.0'));
      expect(url, contains('lomax=36.0'));
      expect(url, isNot(contains('allorigins')));
    });

    test('proxied URL encodes the full OpenSky URL', () {
      final ds = OpenSkyRemoteDataSource(
        proxyUrlTemplate: OpenSkyRemoteDataSource.defaultWebProxyTemplate,
      );
      final url = ds.resolveUrl(BoundingBox.egypt);
      expect(url, startsWith('https://api.allorigins.win/raw?url='));
      final encoded = url.split('url=').last;
      final decoded = Uri.decodeComponent(encoded);
      expect(
        decoded,
        startsWith('https://opensky-network.org/api/states/all?'),
      );
      expect(decoded, contains('lamin=22.0'));
    });

    test('global query has no bounding-box parameters', () {
      final ds = OpenSkyRemoteDataSource(proxyUrlTemplate: '');
      expect(ds.resolveUrl(null), 'https://opensky-network.org/api/states/all');
    });
  });

  group('getFlights decoding', () {
    OpenSkyRemoteDataSource dsWith(_FakeAdapter adapter) {
      final dio = Dio()..httpClientAdapter = adapter;
      return OpenSkyRemoteDataSource(
        dio: dio,
        proxyUrlTemplate: OpenSkyRemoteDataSource.defaultWebProxyTemplate,
      );
    }

    test('parses JSON body served as text/html by a proxy', () async {
      final adapter = _FakeAdapter(
        body: _egyptJson,
        headers: const <String, List<String>>{
          'content-type': <String>['text/html;charset=UTF-8'],
        },
      );
      final result = await dsWith(adapter).getFlights(BoundingBox.egypt);
      expect(result.flights, hasLength(1));
      expect(result.flights.single.callsign, 'EGY101');
      expect(adapter.lastPath, contains('allorigins'));
    });

    test('plain-text body becomes a serverError FlightsFailure', () async {
      final adapter = _FakeAdapter(body: 'Too many requests');
      await expectLater(
        dsWith(adapter).getFlights(BoundingBox.egypt),
        throwsA(
          isA<FlightsFailure>().having(
            (f) => f.code,
            'code',
            FlightsFailureCode.serverError,
          ),
        ),
      );
    });

    test('proxied requests retry once after a connection failure', () async {
      final adapter = _FakeAdapter(body: _egyptJson, failuresBeforeSuccess: 1);
      final result = await dsWith(adapter).getFlights(BoundingBox.egypt);
      expect(result.flights, hasLength(1));
      expect(adapter.calls, 2);
    });

    test('direct requests do not retry', () async {
      final adapter = _FakeAdapter(body: _egyptJson, failuresBeforeSuccess: 1);
      final dio = Dio()..httpClientAdapter = adapter;
      final ds = OpenSkyRemoteDataSource(dio: dio, proxyUrlTemplate: '');
      await expectLater(
        ds.getFlights(BoundingBox.egypt),
        throwsA(isA<FlightsFailure>()),
      );
      expect(adapter.calls, 1);
    });

    test('invalid JSON string becomes a parsing FlightsFailure', () async {
      final adapter = _FakeAdapter(body: '{not json');
      await expectLater(
        dsWith(adapter).getFlights(BoundingBox.egypt),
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

  group('HTTP 429 Retry-After handling', () {
    test('parseRetryAfterSeconds handles valid/missing/invalid values', () {
      expect(OpenSkyRemoteDataSource.parseRetryAfterSeconds('7200'), 7200);
      expect(OpenSkyRemoteDataSource.parseRetryAfterSeconds(' 60 '), 60);
      expect(
        OpenSkyRemoteDataSource.parseRetryAfterSeconds(null),
        defaultRetryAfterSeconds,
      );
      expect(
        OpenSkyRemoteDataSource.parseRetryAfterSeconds('abc'),
        defaultRetryAfterSeconds,
      );
      expect(
        OpenSkyRemoteDataSource.parseRetryAfterSeconds('-5'),
        defaultRetryAfterSeconds,
      );
      expect(
        OpenSkyRemoteDataSource.parseRetryAfterSeconds('0'),
        defaultRetryAfterSeconds,
      );
      expect(
        OpenSkyRemoteDataSource.parseRetryAfterSeconds(''),
        defaultRetryAfterSeconds,
      );
    });

    OpenSkyRemoteDataSource dsWith(_FakeAdapter adapter) {
      final dio = Dio()..httpClientAdapter = adapter;
      return OpenSkyRemoteDataSource(
        dio: dio,
        proxyUrlTemplate: OpenSkyRemoteDataSource.defaultWebProxyTemplate,
      );
    }

    test('429 parses Retry-After header into the failure', () async {
      final adapter = _FakeAdapter(
        body: 'Too many requests',
        statusCode: 429,
        headers: const <String, List<String>>{
          'content-type': <String>['text/plain'],
          'x-rate-limit-retry-after-seconds': <String>['7200'],
        },
      );
      await expectLater(
        dsWith(adapter).getFlights(BoundingBox.egypt),
        throwsA(
          isA<FlightsFailure>()
              .having((f) => f.code, 'code', FlightsFailureCode.rateLimited)
              .having((f) => f.retryAfterSeconds, 'retryAfterSeconds', 7200)
              .having((f) => f.message, 'message', contains('2h')),
        ),
      );
    });

    test('429 without header uses the conservative fallback', () async {
      final adapter = _FakeAdapter(
        body: 'Too many requests',
        statusCode: 429,
        headers: const <String, List<String>>{
          'content-type': <String>['text/plain'],
        },
      );
      await expectLater(
        dsWith(adapter).getFlights(BoundingBox.egypt),
        throwsA(
          isA<FlightsFailure>().having(
            (f) => f.retryAfterSeconds,
            'retryAfterSeconds',
            defaultRetryAfterSeconds,
          ),
        ),
      );
    });

    test('429 is never immediately retried (proxied)', () async {
      final adapter = _FakeAdapter(
        body: 'Too many requests',
        statusCode: 429,
        headers: const <String, List<String>>{
          'content-type': <String>['text/plain'],
          'x-rate-limit-retry-after-seconds': <String>['3600'],
        },
      );
      await expectLater(
        dsWith(adapter).getFlights(BoundingBox.egypt),
        throwsA(isA<FlightsFailure>()),
      );
      expect(adapter.calls, 1);
    });

    test('non-429 proxied failures still retry once', () async {
      final adapter = _FakeAdapter(body: 'boom', statusCode: 502);
      await expectLater(
        dsWith(adapter).getFlights(BoundingBox.egypt),
        throwsA(
          isA<FlightsFailure>().having(
            (f) => f.code,
            'code',
            FlightsFailureCode.serverError,
          ),
        ),
      );
      expect(adapter.calls, 2);
    });
  });
}
