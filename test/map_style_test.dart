import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/ui/map/map_style.dart';

bool _off(List rules, {String? feature, required String element}) => rules.any((r) =>
    r['featureType'] == feature &&
    r['elementType'] == element &&
    (r['stylers'] as List).any((s) => s['visibility'] == 'off'));

void main() {
  test('uzakta bütün Google yazıları gizli', () {
    final rules = jsonDecode(googleMapStyle(zoom: 5)) as List;
    expect(_off(rules, element: 'labels'), isTrue);
  });

  test('şehir yakınlığında yol yazıları açık, idari yazılar gizli', () {
    final rules = jsonDecode(googleMapStyle(zoom: 12)) as List;
    expect(_off(rules, element: 'labels'), isFalse);
    expect(_off(rules, feature: 'administrative', element: 'labels'), isTrue);
  });

  test('Google sınır çizgileri gizli (kendi sınırımız çizilir), renkler var', () {
    for (final z in [4.0, 12.0]) {
      final rules = jsonDecode(googleMapStyle(zoom: z)) as List;
      expect(_off(rules, feature: 'administrative', element: 'geometry'), isTrue);
      expect(rules.any((r) => r['featureType'] == 'water'), isTrue);
    }
  });

  test('uyduda renk kuralı yok (yol çizgileri fotoğrafı örtmesin)', () {
    final rules = jsonDecode(googleMapStyle(zoom: 12, satellite: true)) as List;
    expect(rules.any((r) => (r['stylers'] as List).any((s) => s.containsKey('color'))), isFalse);
    expect(_off(rules, feature: 'administrative', element: 'labels'), isTrue);
  });

  test('yakında da su ve arazi adları gizli (yalnız yol ve mekân yazıları)', () {
    final rules = jsonDecode(googleMapStyle(zoom: 12)) as List;
    expect(_off(rules, feature: 'water', element: 'labels'), isTrue);
    expect(_off(rules, feature: 'landscape', element: 'labels'), isTrue);
  });
}
