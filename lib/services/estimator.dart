import '../models/leg.dart';
import '../models/travel_mode.dart';
import 'geo.dart';

/// Google yokken ya da kota dolduğunda kuş uçuşu mesafeden kaba süre tahmini.
class Estimator {
  static Leg estimate(LatLng a, LatLng b, TravelMode mode) {
    final straight = haversineMeters(a.$1, a.$2, b.$1, b.$2);
    final long = straight > 50000;
    late final double roadM;
    late final double secs;
    switch (mode) {
      case TravelMode.driving:
        roadM = straight * 1.35;
        secs = roadM / _kmh(long ? 70 : 28) + 3 * 60;
      case TravelMode.walking:
        roadM = straight * 1.25;
        secs = roadM / _kmh(4.5);
    }
    return Leg(
      durationSec: secs.round(),
      distanceM: roadM.round(),
      estimated: true,
      polyline: [a, b],
    );
  }

  /// Şehirler arası uçuş: kuş uçuşu mesafe, 3 sa havalimanı + 700 km/sa.
  static Leg flight(LatLng a, LatLng b) {
    final straight = haversineMeters(a.$1, a.$2, b.$1, b.$2);
    return Leg(
      durationSec: (3 * 3600 + straight / _kmh(700)).round(),
      distanceM: straight.round(),
      estimated: true,
      flight: true,
      polyline: [a, b],
    );
  }

  static double _kmh(double kmh) => kmh * 1000 / 3600;
}
