import '../models/leg.dart';
import '../models/travel_mode.dart';

/// Gerçek yol hesabı yapan servis (Google Routes ya da OpenRouteService).
/// Koordinatlar uygulama içi GCJ-02.
abstract class RouteClient {
  /// Tüm çiftlerin (saniye, metre) matrisi; yol yoksa null.
  Future<List<List<(int, int)?>>> routeMatrix(List<LatLng> pts, TravelMode mode);

  Future<Leg> route(LatLng a, LatLng b, TravelMode mode);
}

/// Yol servisi hatası; arayüz kodu buna göre seçer.
abstract class RouteException implements Exception {
  bool get isQuota;
  bool get isKey;
}
