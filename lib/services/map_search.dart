import '../models/leg.dart';
import '../models/place.dart';
import 'china_regions.dart';
import 'geo.dart';
import 'library_search.dart' show fold;

enum MapHitKind { place, province, city }

/// Haritada arama sonucu. [point] GCJ-02 (uygulama içi koordinat).
class MapSearchHit {
  const MapSearchHit(this.kind, this.id, this.title, this.point);
  final MapHitKind kind;

  /// Kayıtlı yerde yer kimliği; eyalet ve şehirde İngilizce adı.
  final String id;
  final String title;
  final LatLng point;
}

/// İnternetsiz arama: kayıtlı yerler, eyaletler, büyük şehirler (bu sırayla).
/// Her türde başta eşleşen önce gelir; Türkmen harfleri katlanır (ý → y).
List<MapSearchHit> searchMap(String query, {required List<Place> places, ChinaRegions? regions, int limit = 8}) {
  final q = fold(query.trim());
  if (q.isEmpty) return const [];

  List<MapSearchHit> ranked(Iterable<MapSearchHit> hits) {
    final starts = <MapSearchHit>[], inside = <MapSearchHit>[];
    for (final h in hits) {
      final t = fold(h.title);
      if (t.startsWith(q)) {
        starts.add(h);
      } else if (t.contains(q)) {
        inside.add(h);
      }
    }
    return [...starts, ...inside];
  }

  final out = [
    ...ranked(places.map((p) => MapSearchHit(MapHitKind.place, p.id, p.name, (p.lat, p.lng)))),
    ...ranked([
      for (final p in regions?.provinces ?? const <Province>[])
        MapSearchHit(MapHitKind.province, p.name, p.name, _gcj(p.label)),
    ]),
    ...ranked([
      for (final c in regions?.cities ?? const <City>[]) MapSearchHit(MapHitKind.city, c.name, c.name, _gcj(c.point)),
    ]),
  ];
  return out.length > limit ? out.sublist(0, limit) : out;
}

LatLng _gcj(LatLng wgs) {
  final g = CoordTransform.wgs84ToGcj02(wgs.$1, wgs.$2);
  return (g.lat, g.lng);
}
