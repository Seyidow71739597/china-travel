import 'package:geolocator/geolocator.dart';

import '../models/leg.dart';
import 'geo.dart';

/// Telefonun o anki konumu (GCJ-02). Alınamazsa null.
abstract class LocationService {
  Future<LatLng?> current();
}

class GeoLocationService implements LocationService {
  @override
  Future<LatLng?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)),
      );
      final g = CoordTransform.wgs84ToGcj02(pos.latitude, pos.longitude);
      return (g.lat, g.lng);
    } catch (_) {
      return null;
    }
  }
}
