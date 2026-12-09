import 'dart:math' as math;

class GeoPoint {
  final double lat;
  final double lng;
  const GeoPoint(this.lat, this.lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

/// Kuş uçuşu mesafe (metre).
double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

double _rad(double d) => d * math.pi / 180.0;

/// Çin koordinat sistemleri arası dönüşüm.
/// - WGS-84: GPS, fotoğraf konumu, uluslararası uygulamalar
/// - GCJ-02: Amap, Google Maps (Çin içi harita), Tencent
/// - BD-09: Baidu
class CoordTransform {
  static const double _a = 6378245.0;
  static const double _ee = 0.00669342162296594323;
  static const double _xPi = math.pi * 3000.0 / 180.0;

  static bool outOfChina(double lat, double lng) =>
      lng < 72.004 || lng > 137.8347 || lat < 0.8293 || lat > 55.8271;

  static GeoPoint wgs84ToGcj02(double lat, double lng) {
    if (outOfChina(lat, lng)) return GeoPoint(lat, lng);
    final d = _delta(lat, lng);
    return GeoPoint(lat + d.lat, lng + d.lng);
  }

  /// Ters dönüşüm (iteratif, ~1e-7 derece hassasiyet).
  static GeoPoint gcj02ToWgs84(double lat, double lng) {
    if (outOfChina(lat, lng)) return GeoPoint(lat, lng);
    var wLat = lat, wLng = lng;
    for (var i = 0; i < 10; i++) {
      final g = wgs84ToGcj02(wLat, wLng);
      final dLat = g.lat - lat, dLng = g.lng - lng;
      wLat -= dLat;
      wLng -= dLng;
      if (dLat.abs() < 1e-9 && dLng.abs() < 1e-9) break;
    }
    return GeoPoint(wLat, wLng);
  }

  static GeoPoint bd09ToGcj02(double lat, double lng) {
    final x = lng - 0.0065, y = lat - 0.006;
    final z = math.sqrt(x * x + y * y) - 0.00002 * math.sin(y * _xPi);
    final theta = math.atan2(y, x) - 0.000003 * math.cos(x * _xPi);
    return GeoPoint(z * math.sin(theta), z * math.cos(theta));
  }

  static GeoPoint _delta(double lat, double lng) {
    var dLat = _tLat(lng - 105.0, lat - 35.0);
    var dLng = _tLng(lng - 105.0, lat - 35.0);
    final radLat = lat / 180.0 * math.pi;
    var magic = math.sin(radLat);
    magic = 1 - _ee * magic * magic;
    final sqrtMagic = math.sqrt(magic);
    dLat = (dLat * 180.0) / ((_a * (1 - _ee)) / (magic * sqrtMagic) * math.pi);
    dLng = (dLng * 180.0) / (_a / sqrtMagic * math.cos(radLat) * math.pi);
    return GeoPoint(dLat, dLng);
  }

  static double _tLat(double x, double y) {
    var ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y +
        0.2 * math.sqrt(x.abs());
    ret += (20.0 * math.sin(6.0 * x * math.pi) + 20.0 * math.sin(2.0 * x * math.pi)) * 2.0 / 3.0;
    ret += (20.0 * math.sin(y * math.pi) + 40.0 * math.sin(y / 3.0 * math.pi)) * 2.0 / 3.0;
    ret += (160.0 * math.sin(y / 12.0 * math.pi) + 320.0 * math.sin(y * math.pi / 30.0)) * 2.0 / 3.0;
    return ret;
  }

  static double _tLng(double x, double y) {
    var ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y +
        0.1 * math.sqrt(x.abs());
    ret += (20.0 * math.sin(6.0 * x * math.pi) + 20.0 * math.sin(2.0 * x * math.pi)) * 2.0 / 3.0;
    ret += (20.0 * math.sin(x * math.pi) + 40.0 * math.sin(x / 3.0 * math.pi)) * 2.0 / 3.0;
    ret += (150.0 * math.sin(x / 12.0 * math.pi) + 300.0 * math.sin(x / 30.0 * math.pi)) * 2.0 / 3.0;
    return ret;
  }
}
