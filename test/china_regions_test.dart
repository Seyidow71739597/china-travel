import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/china_regions.dart';

// İki kare eyalet: Big (0..10) ve Small (10..11); [lng, lat]
const sample = '''
{"outline":[[[0,0],[11,0],[11,10],[0,10],[0,0]]],
 "provinces":[
  {"name":"Big","label":[5,5],"area":100,"rings":[[[0,0],[10,0],[10,10],[0,10],[0,0]]]},
  {"name":"Small","label":[5.3,5],"area":10,"rings":[[[10,0],[11,0],[11,10],[10,10],[10,0]]]}
 ]}''';

void main() {
  final r = ChinaRegions.parse(sample);

  test('parse: [lng,lat] → (lat,lng)', () {
    expect(r.outline.single.first, (0.0, 0.0));
    expect(r.outline.single[1], (0.0, 11.0));
    expect(r.provinces.map((p) => p.name), ['Big', 'Small']);
    expect(r.provinces.first.label, (5.0, 5.0));
  });

  test('provinceAt: içindeki eyaletin adı, dışarıda null', () {
    expect(r.provinceAt((5.0, 5.0)), 'Big');
    expect(r.provinceAt((5.0, 10.5)), 'Small');
    expect(r.provinceAt((20.0, 20.0)), isNull);
  });

  test('detailFor: üç seviye (ülke < 4.5 ≤ eyalet < 7 ≤ şehir)', () {
    expect(detailFor(3.2), MapDetail.country);
    expect(detailFor(4.5), MapDetail.province);
    expect(detailFor(6.9), MapDetail.province);
    expect(detailFor(7), MapDetail.city);
  });

  test('pickMapLabels: eyalet görünümünde çakışmasız eyaletler, şehir görünümünde şehirler', () {
    final withCities = ChinaRegions(outline: r.outline, provinces: r.provinces, cities: const [
      City(name: 'Alpha', point: (5.0, 5.0), rank: 0),
      City(name: 'Beta', point: (2.0, 2.0), rank: 4),
    ]);
    expect(pickMapLabels(withCities, 5).map((l) => l.name), ['Big']);
    expect(pickMapLabels(withCities, 5).single.kind, LabelKind.province);
    final near = pickMapLabels(withCities, 7.5);
    expect(near.every((l) => l.kind == LabelKind.city), isTrue);
    expect(near.map((l) => l.name), ['Alpha']); // rank 4, 7–8 arasında gizli
    expect(pickMapLabels(withCities, 9.5).map((l) => l.name).toSet(), {'Alpha', 'Beta'});
  });

  test('parseCities: [lng,lat] değil lat/lng alanları, önem sırası korunur', () {
    final cs = parseCities('{"cities":[{"name":"Shanghai","lat":31.2,"lng":121.4,"rank":0,"pop":1}]}');
    expect(cs.single.name, 'Shanghai');
    expect(cs.single.point, (31.2, 121.4));
    expect(cs.single.rank, 0);
  });

  test('gerçek dosya okunur: 31 eyalet + Hong Kong + Macau, Tayvan yok', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final real = await loadChinaRegions();
    final names = real.provinces.map((p) => p.name).toSet();
    expect(names, containsAll(['Guangdong', 'Zhejiang', 'Beijing', 'Hong Kong', 'Macau', 'Xinjiang']));
    expect(names.where((n) => n.contains('Taiwan')), isEmpty);
    expect(real.provinceAt((23.13, 113.26)), 'Guangdong'); // Guangzhou (WGS)
    expect(real.provinceAt((29.31, 120.07)), 'Zhejiang'); // Yiwu
    expect(real.provinceAt((25.03, 121.56)), isNull); // Taipei dışarıda
  });

  test('gerçek veri: ülke görünümünde az, eyalet görünümünde daha çok ad; şehirler İngilizce', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final real = await loadChinaRegions();
    final country = pickMapLabels(real, 3.5);
    final province = pickMapLabels(real, 5.5);
    expect(country.length, inInclusiveRange(3, 12));
    expect(province.length, greaterThan(country.length));
    final cities = real.cities.map((c) => c.name).toSet();
    expect(cities, containsAll(['Beijing', 'Shanghai', 'Guangzhou', 'Shenzhen', 'Hong Kong', 'Haikou', 'Shenyang']));
    expect(cities.every((n) => RegExp(r"^[A-Za-z .'-]+$").hasMatch(n)), isTrue);
    // Sınır ~2 km sadeleştirilmiş: ada/kıyı şehri sınırın hemen dışına düşebilir, ama Çin'in yakınında kalır.
    final outside = [for (final c in real.cities) if (!real.contains(c.point)) c.name];
    expect(outside.length, lessThanOrEqualTo(4), reason: outside.join(', '));
    for (final c in real.cities.where((c) => outside.contains(c.name))) {
      final near = real.outline.expand((r) => r).any((p) => (p.$1 - c.point.$1).abs() < 0.3 && (p.$2 - c.point.$2).abs() < 0.3);
      expect(near, isTrue, reason: c.name);
    }
    expect(pickMapLabels(real, 7.2).map((l) => l.name), containsAll(['Beijing', 'Shanghai']));
  });

  test('contains: gerçek dış sınır; komşu ülkeler dışarıda (kaba dikdörtgen değil)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final real = await loadChinaRegions();
    expect(real.contains((29.31, 120.07)), isTrue); // Yiwu
    expect(real.contains((43.83, 87.62)), isTrue); // Urumqi
    expect(real.contains((22.32, 114.17)), isTrue); // Hong Kong
    expect(real.contains((43.24, 76.89)), isFalse); // Almatı
    expect(real.contains((47.92, 106.92)), isFalse); // Ulanbator
    expect(real.contains((37.57, 126.98)), isFalse); // Seul
    expect(real.contains((37.95, 58.38)), isFalse); // Aşgabat
  });

  test('scaleRing: merkez etrafında büyütür', () {
    final ring = [(0.0, 0.0), (0.0, 10.0), (10.0, 10.0)];
    final big = scaleRing(ring, (5.0, 5.0), 1.1);
    expect(big[0].$1, closeTo(-0.5, 1e-9));
    expect(big[0].$2, closeTo(-0.5, 1e-9));
    expect(big[2].$1, closeTo(10.5, 1e-9));
    expect(scaleRing(ring, (5.0, 5.0), 1.0), ring);
  });

  test('byName', () {
    expect(r.byName('Small')!.area, 10);
    expect(r.byName('Yok'), isNull);
  });
}
