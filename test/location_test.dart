import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/geo.dart';
import 'package:travel_planner/services/location_parser.dart';

void main() {
  group('CoordTransform', () {
    test('WGS-84 → GCJ-02 Pekin\'de birkaç yüz metre kaydırır', () {
      final g = CoordTransform.wgs84ToGcj02(39.9087, 116.3975);
      final shift = haversineMeters(39.9087, 116.3975, g.lat, g.lng);
      expect(shift, inInclusiveRange(300, 800));
      expect(g.lng, greaterThan(116.3975));
    });

    test('gidiş-dönüş dönüşümü 1 metreden az sapar', () {
      final g = CoordTransform.wgs84ToGcj02(31.2397, 121.4998);
      final w = CoordTransform.gcj02ToWgs84(g.lat, g.lng);
      expect(haversineMeters(31.2397, 121.4998, w.lat, w.lng), lessThan(1));
    });

    test('Çin dışında dönüşüm yapılmaz', () {
      final g = CoordTransform.wgs84ToGcj02(41.0082, 28.9784); // İstanbul
      expect(g.lat, 41.0082);
      expect(g.lng, 28.9784);
    });
  });

  group('LocationParser', () {
    test('Google Maps yer linki (!3d!4d) ve adı', () {
      final p = LocationParser.parse(
          'https://www.google.com/maps/place/Forbidden+City/@39.9163,116.3903,17z/data=!3m1!4b1!4m6!3m5!1s0x0:0x0!8m2!3d39.9169!4d116.3907');
      expect(p, isNotNull);
      expect(p!.lat, 39.9169);
      expect(p.lng, 116.3907);
      expect(p.label, 'Forbidden City');
      expect(p.system, CoordSystem.gcj02);
    });

    test('Google ?q=lat,lng', () {
      final p = LocationParser.parse('https://maps.google.com/?q=31.2304,121.4737');
      expect(p!.lat, 31.2304);
      expect(p.lng, 121.4737);
    });

    test('Amap position=lng,lat ve name', () {
      final p = LocationParser.parse(
          'https://uri.amap.com/marker?position=116.473195,39.993253&name=望京SOHO');
      expect(p!.lat, 39.993253);
      expect(p.lng, 116.473195);
      expect(p.label, '望京SOHO');
    });

    test('Amap POI linki', () {
      final p = LocationParser.parse('高德地图分享 https://www.amap.com/place/B000A83M61 打开');
      expect(p!.amapPoiId, 'B000A83M61');
    });

    test('Baidu linki BD-09 olarak algılanır', () {
      final p = LocationParser.parse('https://map.baidu.com/?latlng=39.915,116.404&title=x');
      expect(p!.system, CoordSystem.bd09);
    });

    test('düz koordinat; sıra ters de olsa doğru okunur', () {
      final a = LocationParser.parse('39.9087, 116.3975')!;
      final b = LocationParser.parse('116.3975,39.9087')!;
      expect(a.lat, 39.9087);
      expect(b.lat, 39.9087);
      expect(b.lng, 116.3975);
      expect(a.systemIsGuess, isTrue);
    });

    test('anlamsız metin null döner', () {
      expect(LocationParser.parse('merhaba dünya'), isNull);
    });
  });
}
