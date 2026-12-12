import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/leg.dart';
import '../models/travel_mode.dart';
import 'geo.dart';
import 'polyline.dart';
import 'route_client.dart';

class OrsException implements RouteException {
  final int status;
  final String message;
  OrsException(this.status, [this.message = '']);

  @override
  bool get isQuota => status == 429;
  @override
  bool get isKey => status == 401 || status == 403;

  @override
  String toString() => 'OrsException($status $message)';
}

/// OpenRouteService (OSM verisi, WGS-84). Google anahtarı yokken gerçek yol mesafesi ve süresi.
/// Uygulama içi GCJ-02 noktalar gönderilmeden önce WGS-84'e, dönen çizgi GCJ-02'ye çevrilir.
class OrsClient implements RouteClient {
  OrsClient({required this.key, http.Client? http}) : _http = http ?? _defaultClient();

  final String key;
  final http.Client _http;

  static http.Client _defaultClient() => http.Client();

  static const _base = 'https://api.openrouteservice.org/v2';
  static const _timeout = Duration(seconds: 25);

  /// Yer yola uzaksa (fabrika avlusu vb.) en yakın yola bu kadar metre içinde bağlanır.
  static const _snapRadiusM = 5000;

  @override
  Future<List<List<(int, int)?>>> routeMatrix(List<LatLng> pts, TravelMode mode) async {
    final j = await _post('$_base/matrix/${_profile(mode)}', {
      'locations': [for (final p in pts) _lngLat(p)],
      'metrics': ['duration', 'distance'],
    }) as Map;
    final dur = j['durations'] as List;
    final dist = j['distances'] as List;
    return [
      for (var i = 0; i < pts.length; i++)
        [
          for (var k = 0; k < pts.length; k++)
            if (dur[i][k] == null)
              null
            else
              ((dur[i][k] as num).round(), ((dist[i][k] as num?) ?? 0).round())
        ]
    ];
  }

  @override
  Future<Leg> route(LatLng a, LatLng b, TravelMode mode) async {
    final j = await _post('$_base/directions/${_profile(mode)}/geojson', {
      'coordinates': [_lngLat(a), _lngLat(b)],
      'radiuses': [_snapRadiusM, _snapRadiusM],
    }) as Map;
    final features = j['features'] as List?;
    if (features == null || features.isEmpty) throw OrsException(200, 'NO_ROUTE');
    final f = features.first as Map;
    final summary = (f['properties']?['summary'] as Map?) ?? const {};
    final coords = (f['geometry']?['coordinates'] as List?) ?? const [];
    return Leg(
      durationSec: ((summary['duration'] as num?) ?? 0).round(),
      distanceM: ((summary['distance'] as num?) ?? 0).round(),
      polyline: simplifyPolyline([
        for (final c in coords) _gcj((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      ]),
    );
  }

  String _profile(TravelMode m) => m == TravelMode.walking ? 'foot-walking' : 'driving-car';

  List<double> _lngLat(LatLng gcj) {
    final w = CoordTransform.gcj02ToWgs84(gcj.$1, gcj.$2);
    return [w.lng, w.lat];
  }

  LatLng _gcj(double lat, double lng) {
    final g = CoordTransform.wgs84ToGcj02(lat, lng);
    return (g.lat, g.lng);
  }

  Future<Object?> _post(String url, Map<String, dynamic> body) async {
    final r = await _http
        .post(Uri.parse(url),
            headers: {'Content-Type': 'application/json', 'Authorization': key}, body: jsonEncode(body))
        .timeout(_timeout);
    final text = utf8.decode(r.bodyBytes);
    if (r.statusCode != 200) {
      var msg = '';
      try {
        final e = (jsonDecode(text) as Map)['error'];
        msg = e is Map ? '${e['code']} ${e['message']}' : '$e';
      } catch (_) {}
      throw OrsException(r.statusCode, msg);
    }
    return jsonDecode(text);
  }
}
