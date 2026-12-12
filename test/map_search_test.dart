import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/services/china_regions.dart';
import 'package:travel_planner/services/map_search.dart';

void main() {
  const regions = ChinaRegions(
    outline: [],
    provinces: [
      Province(name: 'Zhejiang', label: (29.0, 120.0), area: 10, rings: []),
      Province(name: 'Shanghai', label: (31.2, 121.4), area: 1, rings: []),
    ],
    cities: [
      City(name: 'Shanghai', point: (31.2, 121.5), rank: 0),
      City(name: 'Hangzhou', point: (30.25, 120.17), rank: 2),
    ],
  );
  const places = [
    Place(id: 'A', name: 'Ýiwu bazary', lat: 29.3, lng: 120.07),
    Place(id: 'B', name: 'Hangzhou fabrigi', lat: 30.2, lng: 120.1),
  ];

  test('boş sorgu: sonuç yok', () {
    expect(searchMap('  ', places: places, regions: regions), isEmpty);
  });

  test('kayıtlı yer önce, sonra eyalet, sonra şehir; harf katlanır (ý → y)', () {
    final hits = searchMap('hangz', places: places, regions: regions);
    expect(hits.map((h) => (h.kind, h.title)), [
      (MapHitKind.place, 'Hangzhou fabrigi'),
      (MapHitKind.city, 'Hangzhou'),
    ]);
    expect(searchMap('yiwu', places: places, regions: regions).single.id, 'A');
  });

  test('aynı ad hem eyalet hem şehir: ikisi de çıkar', () {
    final hits = searchMap('shanghai', places: places, regions: regions);
    expect(hits.map((h) => h.kind), [MapHitKind.province, MapHitKind.city]);
  });

  test('noktalar GCJ-02: kayıtlı yer olduğu gibi, eyalet/şehir WGS-84’ten çevrilir', () {
    final place = searchMap('yiwu', places: places, regions: regions).single;
    expect(place.point, (29.3, 120.07));
    final city = searchMap('hangzhou', places: places, regions: regions).last;
    expect(city.kind, MapHitKind.city);
    expect(city.point, isNot((30.25, 120.17))); // GCJ kayması (~500 m)
    expect((city.point.$1 - 30.25).abs(), lessThan(0.01));
  });

  test('başta eşleşen önce gelir; en fazla [limit] sonuç', () {
    final many = [for (var i = 0; i < 20; i++) Place(id: '$i', name: 'Ofis $i', lat: 30, lng: 120)];
    expect(searchMap('ofis', places: many, regions: regions), hasLength(8));
    final order = searchMap('zhou', places: places, regions: regions);
    expect(order.first.title, 'Hangzhou fabrigi'); // kayıtlı yer önce
  });
}
