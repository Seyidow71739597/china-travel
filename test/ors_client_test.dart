import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_planner/models/travel_mode.dart';
import 'package:travel_planner/services/geo.dart';
import 'package:travel_planner/services/ors_client.dart';
import 'package:travel_planner/services/route_client.dart';

void main() {
  // Uygulama içi GCJ-02 nokta; ORS'ye WGS-84 [boylam, enlem] gider.
  const a = (29.3447, 120.0322);
  const b = (29.3100, 120.0700);
  final aw = CoordTransform.gcj02ToWgs84(a.$1, a.$2);
  final bw = CoordTransform.gcj02ToWgs84(b.$1, b.$2);

  http.Response json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

  test('ORS bir RouteClient', () {
    expect(OrsClient(key: 'K'), isA<RouteClient>());
  });

  test('matris: istek (WGS, boylam-enlem, anahtar başlıkta) ve ayrıştırma, yol yoksa null', () async {
    late http.Request req;
    final o = OrsClient(
      key: 'K',
      http: MockClient((r) async {
        req = r;
        return json({
          'durations': [
            [0, 612.4],
            [null, 0]
          ],
          'distances': [
            [0, 5300.6],
            [null, 0]
          ],
        });
      }),
    );
    final m = await o.routeMatrix([a, b], TravelMode.driving);
    expect(req.url.toString(), 'https://api.openrouteservice.org/v2/matrix/driving-car');
    expect(req.headers['Authorization'], 'K');
    final body = jsonDecode(req.body) as Map;
    expect(body['metrics'], ['duration', 'distance']);
    final locs = body['locations'] as List;
    expect(locs[0][0], closeTo(aw.lng, 1e-9));
    expect(locs[0][1], closeTo(aw.lat, 1e-9));
    expect(locs[1][1], closeTo(bw.lat, 1e-9));
    expect(m[0][1], (612, 5301));
    expect(m[1][0], isNull);
    expect(m[0][0], (0, 0));
  });

  test('rota: süre, mesafe, çizgi GCJ-02 noktalarına çevrilir; yürüyüş profili', () async {
    late http.Request req;
    final o = OrsClient(
      key: 'K',
      http: MockClient((r) async {
        req = r;
        return json({
          'features': [
            {
              'geometry': {
                'coordinates': [
                  [aw.lng, aw.lat],
                  [bw.lng, bw.lat]
                ]
              },
              'properties': {
                'summary': {'distance': 5300.4, 'duration': 611.6}
              }
            }
          ]
        });
      }),
    );
    final leg = await o.route(a, b, TravelMode.walking);
    expect(req.url.toString(), 'https://api.openrouteservice.org/v2/directions/foot-walking/geojson');
    final coords = (jsonDecode(req.body) as Map)['coordinates'] as List;
    expect(coords[0][0], closeTo(aw.lng, 1e-9));
    expect(leg.durationSec, 612);
    expect(leg.distanceM, 5300);
    expect(leg.estimated, isFalse);
    expect(leg.polyline.first.$1, closeTo(a.$1, 1e-5));
    expect(leg.polyline.first.$2, closeTo(a.$2, 1e-5));
    expect(leg.polyline.last.$1, closeTo(b.$1, 1e-5));
  });

  test('hatalar: 429 kota, 403 anahtar, boş rota', () async {
    Future<Object?> fail(int status, Object body) async {
      try {
        await OrsClient(key: 'K', http: MockClient((_) async => json(body, status))).route(a, b, TravelMode.driving);
      } catch (e) {
        return e;
      }
      return null;
    }

    final quota = await fail(429, {'error': 'Rate limit exceeded'});
    expect(quota, isA<RouteException>());
    expect((quota as RouteException).isQuota, isTrue);
    final key = await fail(403, {'error': 'Access to this API has been disallowed'});
    expect((key as RouteException).isKey, isTrue);
    final none = await fail(200, {'features': []});
    expect(none, isA<RouteException>());
    expect((none as RouteException).isQuota, isFalse);
  });
}
