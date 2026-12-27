/// Geographic bounding box accepted by the OpenSky states/all API
/// (`lamin`, `lomin`, `lamax`, `lomax` in degrees).
class BoundingBox {
  const BoundingBox({
    required this.lamin,
    required this.lomin,
    required this.lamax,
    required this.lomax,
  });

  /// Southern latitude. Must be within [-90, 90] and < [lamax].
  final double lamin;

  /// Western longitude. Must be within [-180, 180] and < [lomax].
  final double lomin;

  /// Northern latitude. Must be within [-90, 90].
  final double lamax;

  /// Eastern longitude. Must be within [-180, 180].
  final double lomax;

  /// Default area covering Egypt — used as the initial Live Map area so
  /// requests stay within a small, credit-friendly bounding box instead of
  /// pulling the entire global traffic picture.
  static const BoundingBox egypt = BoundingBox(
    lamin: 22.0,
    lomin: 24.5,
    lamax: 32.0,
    lomax: 36.0,
  );

  /// Creates a box only when all values are valid; otherwise returns `null`.
  static BoundingBox? tryCreate({
    required double lamin,
    required double lomin,
    required double lamax,
    required double lomax,
  }) {
    if (!lamin.isFinite ||
        !lomin.isFinite ||
        !lamax.isFinite ||
        !lomax.isFinite) {
      return null;
    }
    if (lamin < -90 || lamax > 90 || lamin >= lamax) return null;
    if (lomin < -180 || lomax > 180 || lomin >= lomax) return null;
    return BoundingBox(lamin: lamin, lomin: lomin, lamax: lamax, lomax: lomax);
  }

  /// Box centered on ([centerLat], [centerLon]) with the given spans in
  /// degrees, clamped to valid ranges. Returns `null` when the center itself
  /// is out of range. Longitudes are clamped (not wrapped) so the result is
  /// always a valid OpenSky query.
  static BoundingBox? around({
    required double centerLat,
    required double centerLon,
    required double latSpan,
    required double lonSpan,
  }) {
    if (centerLat < -90 ||
        centerLat > 90 ||
        centerLon < -180 ||
        centerLon > 180) {
      return null;
    }
    if (latSpan <= 0 ||
        lonSpan <= 0 ||
        !latSpan.isFinite ||
        !lonSpan.isFinite) {
      return null;
    }
    var lamin = centerLat - latSpan / 2;
    var lamax = centerLat + latSpan / 2;
    var lomin = centerLon - lonSpan / 2;
    var lomax = centerLon + lonSpan / 2;

    if (lamin < -90) lamin = -90;
    if (lamax > 90) lamax = 90;
    if (lomin < -180) lomin = -180;
    if (lomax > 180) lomax = 180;

    return tryCreate(lamin: lamin, lomin: lomin, lamax: lamax, lomax: lomax);
  }

  double get centerLat => (lamin + lamax) / 2;
  double get centerLon => (lomin + lomax) / 2;
  double get latSpan => lamax - lamin;
  double get lonSpan => lomax - lomin;

  /// OpenSky query parameters (`lamin`, `lomin`, `lamax`, `lomax`).
  Map<String, String> toQueryParameters() => <String, String>{
    'lamin': lamin.toString(),
    'lomin': lomin.toString(),
    'lamax': lamax.toString(),
    'lomax': lomax.toString(),
  };

  /// Stable key used for request caching/deduplication.
  String get cacheKey =>
      '${lamin.toStringAsFixed(3)},${lomin.toStringAsFixed(3)},'
      '${lamax.toStringAsFixed(3)},${lomax.toStringAsFixed(3)}';

  @override
  bool operator ==(Object other) =>
      other is BoundingBox &&
      other.lamin == lamin &&
      other.lomin == lomin &&
      other.lamax == lamax &&
      other.lomax == lomax;

  @override
  int get hashCode => Object.hash(lamin, lomin, lamax, lomax);

  @override
  String toString() =>
      'BoundingBox(lamin: $lamin, lomin: $lomin, lamax: $lamax, lomax: $lomax)';
}
