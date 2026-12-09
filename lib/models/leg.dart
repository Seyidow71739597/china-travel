/// (enlem, boylam), GCJ-02.
typedef LatLng = (double lat, double lng);

/// İki nokta arasındaki yol.
class Leg {
  final int durationSec;
  final int distanceM;

  /// Haritada çizilecek yol (GCJ-02, sadeleştirilmiş).
  final List<LatLng> polyline;

  /// true ise Google yerine kuş uçuşu tahminden hesaplandı.
  final bool estimated;

  const Leg({
    required this.durationSec,
    required this.distanceM,
    this.polyline = const [],
    this.estimated = false,
  });

  int get minutes => (durationSec / 60).round();

  Map<String, dynamic> toJson() => {
        'durationSec': durationSec,
        'distanceM': distanceM,
        'polyline': [for (final p in polyline) [p.$1, p.$2]],
        'estimated': estimated,
      };

  factory Leg.fromJson(Map<String, dynamic> j) => Leg(
        durationSec: (j['durationSec'] as num).toInt(),
        distanceM: (j['distanceM'] as num).toInt(),
        polyline: [
          for (final p in ((j['polyline'] as List?) ?? const []).cast<List>())
            ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
        estimated: (j['estimated'] as bool?) ?? false,
      );
}
