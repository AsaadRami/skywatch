import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/bounding_box.dart';
import '../../domain/entities/flights_failure.dart';
import '../../domain/entities/flight.dart';
import '../models/opensky_state_vector_model.dart';

/// OpenSky Network remote data source (`GET /api/states/all`).
///
/// Browser/CORS note (root cause of the Chrome Live Map failure): OpenSky
/// always responds with
/// `Access-Control-Allow-Origin: https://opensky-network.org`, i.e. only its
/// own origin is allowed. A browser on any other origin (localhost, the
/// deployed web app) therefore cannot read API responses directly — the
/// request is blocked by the browser before Dio sees a response. Native platforms
/// (Android/iOS/desktop) have no CORS restriction and call OpenSky directly.
///
/// On web the request is therefore routed through a configurable CORS proxy
/// (`{url}` is replaced with the fully-encoded OpenSky URL). The default is
/// the public allorigins proxy; replace [FlightsConfig.webProxyUrlTemplate]
/// with a self-hosted proxy (e.g. a Cloud Function) for production
/// reliability. See the Phase 3 review notes.
///
/// All transport/parse errors are converted to [FlightsFailure]; raw Dio
/// exceptions never leak to the presentation layer.
class OpenSkyRemoteDataSource {
  OpenSkyRemoteDataSource({Dio? dio, String? proxyUrlTemplate})
    : _proxyTemplate =
          proxyUrlTemplate ?? (kIsWeb ? defaultWebProxyTemplate : null),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: Duration(
                seconds:
                    (proxyUrlTemplate ??
                            (kIsWeb ? defaultWebProxyTemplate : null)) ==
                        null
                    ? 30
                    : 60,
              ),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final Dio _dio;
  final String? _proxyTemplate;

  static const String apiBaseUrl = 'https://opensky-network.org/api';
  static const String statesPath = '/states/all';

  /// Default public CORS proxy used on web. Swap for a self-hosted proxy
  /// endpoint for production (see class doc).
  static const String defaultWebProxyTemplate =
      'https://api.allorigins.win/raw?url={url}';

  bool get isProxied => _proxyTemplate != null && _proxyTemplate.isNotEmpty;

  /// Builds the effective request URL for [boundingBox].
  @visibleForTesting
  String resolveUrl(BoundingBox? boundingBox) {
    final query = boundingBox == null
        ? ''
        : Uri(queryParameters: boundingBox.toQueryParameters()).query;
    final direct = '$apiBaseUrl$statesPath${query.isEmpty ? '' : '?$query'}';
    if (!isProxied) return direct;
    return _proxyTemplate!.replaceAll('{url}', Uri.encodeComponent(direct));
  }

  /// Fetches flights, optionally limited to [boundingBox].
  Future<({List<Flight> flights, DateTime fetchedAt})> getFlights(
    BoundingBox? boundingBox,
  ) async {
    final url = resolveUrl(boundingBox);
    final attempts = isProxied ? 2 : 1;

    for (var attempt = 1; attempt <= attempts; attempt++) {
      try {
        final response = await _dio.get<dynamic>(
          url,
          options: Options(responseType: ResponseType.plain),
        );
        final statusCode = response.statusCode;
        _logDebug(
          'GET ${_hostAndPath(url)} via $_via '
          'status=$statusCode attempt=$attempt/$attempts',
        );
        final data = _decodeBody(response.data);
        return OpenSkyStateVectorModel.parseResponse(data);
      } on FlightsFailure {
        rethrow;
      } on DioException catch (e) {
        _logFailure(e, url, attempt, attempts);
        // Never immediately retry HTTP 429: the server asked us to wait
        // (Retry-After); retrying now only burns quota. The repository-level
        // cooldown (see FlightsRepositoryImpl) suppresses further calls.
        if (attempt < attempts && e.response?.statusCode != 429) {
          continue; // one retry via flaky public proxy (non-429 only)
        }
        throw _mapDioException(e);
      } catch (error) {
        final errorType = error.runtimeType;
        _logDebug(
          'GET ${_hostAndPath(url)} via $_via '
          'unexpected error=$errorType attempt=$attempt/$attempts',
        );
        throw unknownFlightsFailure;
      }
    }
    throw unknownFlightsFailure; // unreachable, loop always returns/throws
  }

  String get _via => isProxied ? 'worker-proxy' : 'direct';

  static String _hostAndPath(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return '<unparsable-url>';
    // Scheme/host/path only — never log query values or headers.
    return '${uri.scheme}://${uri.host}${uri.path}';
  }

  void _logFailure(DioException e, String url, int attempt, int attempts) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    var excerpt = '';
    if (data is String && data.isNotEmpty) {
      excerpt =
          ' body="${data.trim().length > 200 ? '${data.trim().substring(0, 200)}…' : data.trim()}"';
    }
    _logDebug(
      'GET ${_hostAndPath(url)} via $_via status=$status '
      'type=${e.type.name} attempt=$attempt/$attempts$excerpt',
    );
  }

  /// Development-only diagnostics. Release/profile builds emit nothing;
  /// URLs are logged as scheme/host/path only and bodies are truncated.
  void _logDebug(String message) {
    if (!kDebugMode) return;
    debugPrint('[flights] $message');
  }

  Map<String, dynamic> _decodeBody(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String) {
      final trimmed = data.trim();
      if (!trimmed.startsWith('{')) {
        // e.g. a plain-text proxy/rate-limit message instead of JSON.
        throw const FlightsFailure(
          code: FlightsFailureCode.serverError,
          message: 'Flight data service is unavailable. Please try again.',
          arabicMessage: 'خدمة بيانات الرحلات غير متاحة حاليًا. حاول مرة أخرى.',
        );
      }
      dynamic decoded;
      try {
        decoded = jsonDecode(trimmed);
      } on FormatException {
        throw const FlightsFailure(
          code: FlightsFailureCode.parsing,
          message: 'Unexpected flight data. Please try again.',
          arabicMessage: 'بيانات رحلات غير متوقعة. حاول مرة أخرى.',
        );
      }
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    throw const FlightsFailure(
      code: FlightsFailureCode.parsing,
      message: 'Unexpected flight data. Please try again.',
      arabicMessage: 'بيانات رحلات غير متوقعة. حاول مرة أخرى.',
    );
  }

  /// Parses `X-Rate-Limit-Retry-After-Seconds` safely; missing, malformed,
  /// zero, or negative values fall back to [defaultRetryAfterSeconds].
  static int parseRetryAfterSeconds(String? raw) {
    final parsed = raw == null ? null : int.tryParse(raw.trim());
    if (parsed == null || parsed <= 0) return defaultRetryAfterSeconds;
    return parsed;
  }

  FlightsFailure _mapDioException(DioException e) {
    final status = e.response?.statusCode;
    if (status == 429) {
      final retryAfter = parseRetryAfterSeconds(
        e.response?.headers.value('x-rate-limit-retry-after-seconds'),
      );
      return FlightsFailure.rateLimited(retryAfterSeconds: retryAfter);
    }
    if (status == 401 || status == 403) {
      return const FlightsFailure(
        code: FlightsFailureCode.serverError,
        message: 'Flight data access was denied. Please try again later.',
        arabicMessage:
            'تم رفض الوصول إلى بيانات الرحلات. حاول مرة أخرى لاحقًا.',
      );
    }
    if (status != null && status >= 500) {
      return const FlightsFailure(
        code: FlightsFailureCode.serverError,
        message: 'Flight data service is unavailable. Please try again.',
        arabicMessage: 'خدمة بيانات الرحلات غير متاحة حاليًا. حاول مرة أخرى.',
      );
    }
    if (status == 400) {
      return const FlightsFailure(
        code: FlightsFailureCode.parsing,
        message: 'Invalid area. Please choose a different area.',
        arabicMessage: 'منطقة غير صالحة. اختر منطقة أخرى.',
      );
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const FlightsFailure(
          code: FlightsFailureCode.network,
          message: 'Network error. Please check your connection.',
          arabicMessage: 'خطأ في الشبكة. تحقق من اتصالك.',
        );
      default:
        return unknownFlightsFailure;
    }
  }
}
