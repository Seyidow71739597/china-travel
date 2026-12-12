import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/leg.dart';
import '../models/travel_mode.dart';
import 'polyline.dart';
import 'route_client.dart';

class GoogleException implements RouteException {
  final int status;
  final String code;
  GoogleException(this.status, [this.code = '']);

  @override
  bool get isQuota => status == 429 || code == 'RESOURCE_EXHAUSTED';
  @override
  bool get isKey =>
      status == 403 || code == 'PERMISSION_DENIED' || code.contains('API_KEY_INVALID');

  @override
  String toString() => 'GoogleException($status $code)';
}

class PlaceCandidate {
  final String name;
  final String address;
  final double lat;
  final double lng;
  const PlaceCandidate({required this.name, required this.address, required this.lat, required this.lng});
}

/// Google Places (New) ve Routes REST çağrıları. Koordinatlar Çin'de GCJ-02 kabul edilir.
class GoogleClient implements RouteClient {
  GoogleClient({required this.key, this.languageCode, http.Client? http})
      : _http = http ?? _defaultClient();

  final String key;
  final String? languageCode;
  final http.Client _http;

  static http.Client _defaultClient() => http.Client();

  static const _timeout = Duration(seconds: 20);

  Future<List<PlaceCandidate>> searchText(String q) async {
    final j = await _post(
      'https://places.googleapis.com/v1/places:searchText',
      'places.displayName,places.formattedAddress,places.location',
      {
        'textQuery': q,
        'regionCode': 'CN',
        if (languageCode != null) 'languageCode': languageCode,
      },
    ) as Map;
    return [
      for (final p in (j['places'] as List?) ?? const [])
        if (p['location'] != null)
          PlaceCandidate(
            name: (p['displayName']?['text'] as String?) ?? '',
            address: (p['formattedAddress'] as String?) ?? '',
            lat: (p['location']['latitude'] as num).toDouble(),
            lng: (p['location']['longitude'] as num).toDouble(),
          ),
    ];
  }

  /// Tüm çiftlerin (saniye, metre) matrisi; yol yoksa null. En fazla 25 nokta.
  @override
  Future<List<List<(int, int)?>>> routeMatrix(List<LatLng> pts, TravelMode mode) async {
    final wps = [for (final p in pts) {'waypoint': _wp(p)}];
    final j = await _post(
      'https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix',
      'originIndex,destinationIndex,duration,distanceMeters,condition',
      {'origins': wps, 'destinations': wps, 'travelMode': _mode(mode)},
    );
    final out = List.generate(pts.length, (_) => List<(int, int)?>.filled(pts.length, null));
    for (final e in (j as List)) {
      if (e['condition'] != 'ROUTE_EXISTS') continue;
      final o = (e['originIndex'] as num?)?.toInt() ?? 0;
      final d = (e['destinationIndex'] as num?)?.toInt() ?? 0;
      out[o][d] = (_sec(e['duration']), (e['distanceMeters'] as num?)?.toInt() ?? 0);
    }
    return out;
  }

  @override
  Future<Leg> route(LatLng a, LatLng b, TravelMode mode) async {
    final j = await _post(
      'https://routes.googleapis.com/directions/v2:computeRoutes',
      'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline',
      {'origin': _wp(a), 'destination': _wp(b), 'travelMode': _mode(mode)},
    ) as Map;
    final routes = j['routes'] as List?;
    if (routes == null || routes.isEmpty) throw GoogleException(200, 'NO_ROUTE');
    final r = routes.first as Map;
    return Leg(
      durationSec: _sec(r['duration']),
      distanceM: (r['distanceMeters'] as num?)?.toInt() ?? 0,
      polyline: simplifyPolyline(
          decodeGooglePolyline((r['polyline']?['encodedPolyline'] as String?) ?? '')),
    );
  }

  /// Google'a ulaşılabiliyor mu (Çin'de VPN kapalıyken false).
  Future<bool> reachable() async {
    try {
      final r = await _http
          .get(Uri.parse('https://www.google.com/generate_204'))
          .timeout(const Duration(seconds: 5));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _wp(LatLng p) => {
        'location': {
          'latLng': {'latitude': p.$1, 'longitude': p.$2}
        }
      };

  String _mode(TravelMode m) => m == TravelMode.walking ? 'WALK' : 'DRIVE';

  int _sec(Object? d) =>
      d is String ? (double.tryParse(d.replaceAll('s', '')) ?? 0).round() : 0;

  Future<Object?> _post(String url, String fieldMask, Map<String, dynamic> body) async {
    final r = await _http
        .post(Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': key,
              'X-Goog-FieldMask': fieldMask,
            },
            body: jsonEncode(body))
        .timeout(_timeout);
    final text = utf8.decode(r.bodyBytes);
    if (r.statusCode != 200) {
      String code = '';
      try {
        code = ((jsonDecode(text) as Map)['error']?['status'] as String?) ?? '';
      } catch (_) {}
      throw GoogleException(r.statusCode, code);
    }
    return jsonDecode(text);
  }
}
