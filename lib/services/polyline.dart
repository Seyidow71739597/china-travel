import '../models/leg.dart';

/// Google "encoded polyline" metnini (lat, lng) listesine çevirir.
List<LatLng> decodeGooglePolyline(String s) {
  final out = <LatLng>[];
  var i = 0, lat = 0, lng = 0;
  int next() {
    var result = 0, shift = 0, b = 0;
    do {
      b = s.codeUnitAt(i++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20 && i < s.length);
    // ~x yerine -x-1: web'de (JavaScript) ~ işaretsiz 32 bit verir, negatif farklar bozulur.
    return (result & 1) != 0 ? -(result >> 1) - 1 : (result >> 1);
  }

  while (i < s.length) {
    lat += next();
    if (i >= s.length) break;
    lng += next();
    out.add((lat / 1e5, lng / 1e5));
  }
  return out;
}

/// Eşit aralıkla seyrelterek en fazla [max] nokta bırakır; uçlar korunur.
List<LatLng> simplifyPolyline(List<LatLng> pts, {int max = 200}) {
  if (pts.length <= max) return pts;
  final step = (pts.length - 1) / (max - 1);
  return [for (var i = 0; i < max; i++) pts[(i * step).round()]];
}
