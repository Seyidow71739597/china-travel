import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import '../models/leg.dart';

/// Bir eyalet (ya da Hong Kong / Macau). Koordinatlar WGS-84.
class Province {
  const Province({required this.name, required this.label, required this.area, required this.rings});
  final String name;
  final LatLng label;
  final double area;
  final List<List<LatLng>> rings;
}

/// Büyük şehir (Natural Earth, `assets/geo/cities.json`). Koordinat WGS-84; ad İngilizce.
class City {
  const City({required this.name, required this.point, required this.rank});
  final String name;
  final LatLng point;

  /// Küçük = önemli (Natural Earth scalerank).
  final int rank;
}

List<City> parseCities(String source) => [
      for (final c in (jsonDecode(source) as Map<String, dynamic>)['cities'] as List)
        City(
          name: c['name'] as String,
          point: ((c['lat'] as num).toDouble(), (c['lng'] as num).toDouble()),
          rank: (c['rank'] as num).toInt(),
        ),
    ];

/// Çin dış sınırı, eyaletler ve büyük şehirler (Natural Earth, `assets/geo/`).
class ChinaRegions {
  const ChinaRegions({required this.outline, required this.provinces, this.cities = const []});
  final List<List<LatLng>> outline;

  /// Önem sırasıyla.
  final List<City> cities;

  /// Büyükten küçüğe.
  final List<Province> provinces;

  factory ChinaRegions.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    List<List<LatLng>> rings(Object? raw) => [
          for (final ring in raw as List)
            [
              for (final pt in ring as List)
                (((pt as List)[1] as num).toDouble(), (pt[0] as num).toDouble()),
            ],
        ];
    final ps = [
      for (final p in j['provinces'] as List)
        Province(
          name: p['name'] as String,
          label: (((p['label'] as List)[1] as num).toDouble(), ((p['label'] as List)[0] as num).toDouble()),
          area: (p['area'] as num).toDouble(),
          rings: rings(p['rings']),
        ),
    ]..sort((a, b) => b.area.compareTo(a.area));
    return ChinaRegions(outline: rings(j['outline']), provinces: ps);
  }

  Province? byName(String name) {
    for (final p in provinces) {
      if (p.name == name) return p;
    }
    return null;
  }

  /// Nokta (WGS-84) Çin'in dış sınırı içinde mi.
  bool contains(LatLng p) => outline.any((ring) => _inside(p, ring));

  /// Noktayı (WGS-84) içeren eyaletin adı; Çin dışında null.
  String? provinceAt(LatLng p) {
    for (final pr in provinces) {
      for (final ring in pr.rings) {
        if (_inside(p, ring)) return pr.name;
      }
    }
    return null;
  }

  static bool _inside(LatLng p, List<LatLng> ring) {
    var inside = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final (yi, xi) = ring[i];
      final (yj, xj) = ring[j];
      if ((yi > p.$1) != (yj > p.$1) && p.$2 < (xj - xi) * (p.$1 - yi) / (yj - yi) + xi) inside = !inside;
    }
    return inside;
  }
}

ChinaRegions? _cached;

Future<ChinaRegions> loadChinaRegions() async {
  if (_cached != null) return _cached!;
  final base = ChinaRegions.parse(await rootBundle.loadString('assets/geo/china.json'));
  final cities = parseCities(await rootBundle.loadString('assets/geo/cities.json'));
  return _cached = ChinaRegions(outline: base.outline, provinces: base.provinces, cities: cities);
}

/// Haritanın üç ayrıntı seviyesi.
enum MapDetail { country, province, city }

MapDetail detailFor(double zoom) => zoom < 4.5
    ? MapDetail.country
    : zoom < 7
        ? MapDetail.province
        : MapDetail.city;

enum LabelKind { province, city }

/// Haritaya uygulamanın kendi çizdiği İngilizce ad (WGS-84).
class MapLabel {
  const MapLabel(this.name, this.point, this.kind);
  final String name;
  final LatLng point;
  final LabelKind kind;
}

/// Ad kutusunun genişliği (mantıksal piksel).
double labelWidth(String name, LabelKind kind) =>
    kind == LabelKind.province ? name.length * 7.0 + 12 : name.length * 6.5 + 20;

/// Yakınlığa göre çakışmayan adlar.
/// Ülke: yalnız birkaç büyük eyalet (geniş boşlukla). Eyalet: bütün eyaletler.
/// Şehir: önemine göre şehirler (7–8 rank ≤ 2, 8–9 rank ≤ 3, sonra hepsi); eyalet adı yok.
List<MapLabel> pickMapLabels(ChinaRegions r, double zoom) {
  final detail = detailFor(zoom);
  final List<MapLabel> candidates;
  final double pad;
  if (detail == MapDetail.city) {
    final maxRank = zoom < 8 ? 2 : (zoom < 9 ? 3 : 99);
    candidates = [
      for (final c in r.cities)
        if (c.rank <= maxRank) MapLabel(c.name, c.point, LabelKind.city),
    ];
    pad = 6;
  } else {
    candidates = [for (final p in r.provinces) MapLabel(p.name, p.label, LabelKind.province)];
    pad = detail == MapDetail.country ? 28 : 2;
  }
  final scale = 256 * math.pow(2, zoom);
  final taken = <(double, double, double, double)>[];
  final out = <MapLabel>[];
  for (final l in candidates) {
    final x = (l.point.$2 + 180) / 360 * scale;
    final s = math.sin(l.point.$1 * math.pi / 180);
    final y = (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * scale;
    final w = labelWidth(l.name, l.kind) / 2 + pad, h = 9 + pad;
    final b = (x - w, y - h, x + w, y + h);
    if (taken.any((t) => b.$1 < t.$3 && t.$1 < b.$3 && b.$2 < t.$4 && t.$2 < b.$4)) continue;
    taken.add(b);
    out.add(l);
  }
  return out;
}

/// Halkayı [center] etrafında [factor] kadar büyütür (seçilen eyaletin öne çıkması için).
List<LatLng> scaleRing(List<LatLng> ring, LatLng center, double factor) => [
      for (final (lat, lng) in ring) (center.$1 + (lat - center.$1) * factor, center.$2 + (lng - center.$2) * factor),
    ];
