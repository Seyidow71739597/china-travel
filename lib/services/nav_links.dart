import '../models/leg.dart';
import '../models/travel_mode.dart';

/// Google Maps uygulaması bir rotada en fazla 9 ara durak kabul eder.
const _maxWaypoints = 9;

String _c(LatLng p) => '${p.$1.toStringAsFixed(6)},${p.$2.toStringAsFixed(6)}';

/// Bir günün duraklarını sırayla Google Maps'te açan linkler (anahtar gerekmez).
/// Başlangıç yoksa ilk durak başlangıç olur. Uzun günler parçalara bölünür;
/// her parça öncekinin bittiği duraktan başlar.
List<String> dayRouteUrls(LatLng? start, List<LatLng> stops, TravelMode mode) {
  if (stops.isEmpty) return const [];
  final m = mode == TravelMode.walking ? 'walking' : 'driving';
  final all = [if (start != null) start, ...stops];
  if (all.length == 1) {
    return ['https://www.google.com/maps/dir/?api=1&destination=${_c(all.first)}&travelmode=$m'];
  }
  final urls = <String>[];
  var from = 0;
  while (from < all.length - 1) {
    final to = (from + _maxWaypoints + 1).clamp(0, all.length - 1);
    final mid = all.sublist(from + 1, to);
    urls.add('https://www.google.com/maps/dir/?api=1&origin=${_c(all[from])}'
        '&destination=${_c(all[to])}'
        '${mid.isEmpty ? '' : '&waypoints=${mid.map(_c).join('%7C')}'}'
        '&travelmode=$m');
    from = to;
  }
  return urls;
}

/// Kullanıcının yazdığı site adresini açılabilir linke çevirir: şema yoksa https eklenir.
/// Boşsa ya da adres gibi görünmüyorsa (boşluk var, nokta yok) null.
Uri? websiteUri(String raw) {
  final t = raw.trim();
  if (t.isEmpty || t.contains(' ') || !t.contains('.')) return null;
  final withScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(t) ? t : 'https://$t';
  final u = Uri.tryParse(withScheme);
  return (u == null || u.host.isEmpty) ? null : u;
}
