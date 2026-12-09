import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_planner/models/travel_mode.dart';
import 'package:travel_planner/services/google_client.dart';

void main() {
  test('searchText istek başlıkları, gövdesi ve ayrıştırma', () async {
    late http.Request req;
    final g = GoogleClient(
      key: 'K',
      languageCode: 'ru',
      http: MockClient((r) async {
        req = r;
        return http.Response(
            jsonEncode({
              'places': [
                {
                  'displayName': {'text': 'Рынок Иу'},
                  'formattedAddress': 'Yiwu',
                  'location': {'latitude': 29.33, 'longitude': 120.1}
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final res = await g.searchText('yiwu market');
    expect(req.url.toString(), 'https://places.googleapis.com/v1/places:searchText');
    expect(req.headers['X-Goog-Api-Key'], 'K');
    expect(req.headers['X-Goog-FieldMask'],
        'places.displayName,places.formattedAddress,places.location');
    expect(jsonDecode(req.body),
        {'textQuery': 'yiwu market', 'regionCode': 'CN', 'languageCode': 'ru'});
    expect(res.single.name, 'Рынок Иу');
    expect(res.single.address, 'Yiwu');
    expect((res.single.lat, res.single.lng), (29.33, 120.1));
  });

  test('searchText boş yanıt → boş liste', () async {
    final g = GoogleClient(key: 'K', http: MockClient((r) async => http.Response('{}', 200)));
    expect(await g.searchText('x'), isEmpty);
  });

  test('routeMatrix: ROUTE_NOT_FOUND → null, süre "123s" → 123', () async {
    late Map body;
    final g = GoogleClient(
      key: 'K',
      http: MockClient((r) async {
        body = jsonDecode(r.body) as Map;
        expect(r.url.toString(),
            'https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix');
        expect(r.headers['X-Goog-FieldMask'],
            'originIndex,destinationIndex,duration,distanceMeters,condition');
        return http.Response(
            jsonEncode([
              {'originIndex': 0, 'destinationIndex': 1, 'duration': '123s', 'distanceMeters': 900, 'condition': 'ROUTE_EXISTS'},
              {'originIndex': 1, 'destinationIndex': 0, 'condition': 'ROUTE_NOT_FOUND'},
              {'originIndex': 0, 'destinationIndex': 0, 'duration': '0s', 'condition': 'ROUTE_EXISTS'},
              {'originIndex': 1, 'destinationIndex': 1, 'duration': '0s', 'condition': 'ROUTE_EXISTS'},
            ]),
            200);
      }),
    );
    final m = await g.routeMatrix([(29.0, 120.0), (29.1, 120.1)], TravelMode.walking);
    expect(body['travelMode'], 'WALK');
    expect((body['origins'] as List).length, 2);
    expect(body['origins'][0], {
      'waypoint': {
        'location': {
          'latLng': {'latitude': 29.0, 'longitude': 120.0}
        }
      }
    });
    expect(m[0][1], (123, 900));
    expect(m[1][0], isNull);
    expect(m[0][0], (0, 0));
  });

  test('route polyline çözülür, süre ve mesafe okunur', () async {
    final g = GoogleClient(
      key: 'K',
      http: MockClient((r) async {
        expect(r.url.toString(), 'https://routes.googleapis.com/directions/v2:computeRoutes');
        expect(r.headers['X-Goog-FieldMask'],
            'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline');
        expect((jsonDecode(r.body) as Map)['travelMode'], 'DRIVE');
        return http.Response(
            jsonEncode({
              'routes': [
                {
                  'duration': '720s',
                  'distanceMeters': 4100,
                  'polyline': {'encodedPolyline': r'_p~iF~ps|U_ulLnnqC_mqNvxq`@'}
                }
              ]
            }),
            200);
      }),
    );
    final leg = await g.route((38.5, -120.2), (43.252, -126.453), TravelMode.driving);
    expect(leg.durationSec, 720);
    expect(leg.distanceM, 4100);
    expect(leg.polyline.length, 3);
    expect(leg.estimated, isFalse);
  });

  test('route boş → GoogleException', () async {
    final g = GoogleClient(key: 'K', http: MockClient((r) async => http.Response('{}', 200)));
    expect(() => g.route((1.0, 1.0), (2.0, 2.0), TravelMode.driving), throwsA(isA<GoogleException>()));
  });

  test('429 → isQuota, 403 → isKey', () async {
    for (final (code, quota, key) in [(429, true, false), (403, false, true)]) {
      final g = GoogleClient(
          key: 'K',
          http: MockClient((r) async => http.Response('{"error":{"status":"X"}}', code)));
      try {
        await g.searchText('x');
        fail('atmalıydı');
      } on GoogleException catch (e) {
        expect(e.status, code);
        expect(e.isQuota, quota);
        expect(e.isKey, key);
      }
    }
  });

  test('reachable: 204 → true, hata → false', () async {
    expect(await GoogleClient(key: '', http: MockClient((r) async => http.Response('', 204))).reachable(), isTrue);
    expect(await GoogleClient(key: '', http: MockClient((r) async => throw http.ClientException('x'))).reachable(), isFalse);
  });
}
