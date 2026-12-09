import 'geo.dart';

enum CoordSystem { wgs84, gcj02, bd09 }

/// Kullanıcının yapıştırdığı metinden (link ya da koordinat) çıkarılan konum.
class ParsedLocation {
  final double? lat;
  final double? lng;
  final CoordSystem system;

  /// true ise koordinat sistemi tahmin edildi (düz "lat,lng" metni);
  /// arayüz kullanıcıya WGS-84 / GCJ-02 seçimi sunmalı.
  final bool systemIsGuess;

  /// Linkte yer adı varsa.
  final String? label;

  /// Amap POI kimliği (ör. B000A83M61): koordinat yerine API'den çözülür.
  final String? amapPoiId;

  const ParsedLocation({
    this.lat,
    this.lng,
    this.system = CoordSystem.gcj02,
    this.systemIsGuess = false,
    this.label,
    this.amapPoiId,
  });

  bool get hasCoords => lat != null && lng != null;

  /// Amap ile uyumlu GCJ-02 koordinat.
  GeoPoint? toGcj02() {
    if (!hasCoords) return null;
    return switch (system) {
      CoordSystem.gcj02 => GeoPoint(lat!, lng!),
      CoordSystem.wgs84 => CoordTransform.wgs84ToGcj02(lat!, lng!),
      CoordSystem.bd09 => CoordTransform.bd09ToGcj02(lat!, lng!),
    };
  }

  ParsedLocation withSystem(CoordSystem s) => ParsedLocation(
        lat: lat,
        lng: lng,
        system: s,
        systemIsGuess: false,
        label: label,
        amapPoiId: amapPoiId,
      );
}

class LocationParser {
  static final _urlRe = RegExp(r'https?://[^\s，。]+');
  static final _google3d4d = RegExp(r'!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)');
  static final _googleAt = RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)');
  static final _pairRe =
      RegExp(r'(-?\d{1,3}\.\d+)\s*[,，\s]\s*(-?\d{1,3}\.\d+)');
  static final _amapPoiRe = RegExp(r'/place/(B[0-9A-Z]{9})');
  static final _googlePlaceName = RegExp(r'/place/([^/@?]+)');

  /// Metindeki ilk URL (paylaşım metinlerinde link genelde yazının içinde olur).
  static String? extractUrl(String text) => _urlRe.firstMatch(text)?.group(0);

  /// Yönlendirme ile açılması gereken kısa link mi?
  static bool isShortLink(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return host == 'maps.app.goo.gl' ||
        host == 'goo.gl' ||
        host.startsWith('surl.amap.com') ||
        host == 'j.map.baidu.com' ||
        host == 'url.cn';
  }

  static ParsedLocation? parse(String input) {
    final text = input.trim();
    if (text.isEmpty) return null;
    final url = extractUrl(text);
    if (url != null) {
      final fromUrl = _parseUrl(url);
      if (fromUrl != null) return fromUrl;
    }
    return _parsePlain(text);
  }

  static ParsedLocation? _parseUrl(String rawUrl) {
    final url = _safeDecode(rawUrl);
    final uri = Uri.tryParse(rawUrl);
    final host = (uri?.host ?? '').toLowerCase();
    final isAmap = host.contains('amap.com') ||
        host.contains('autonavi.com') ||
        host.contains('gaode.com') ||
        rawUrl.startsWith('amapuri:') ||
        rawUrl.startsWith('androidamap:');
    final isBaidu = host.contains('baidu.com');
    final isGoogle = host.contains('google.') || host.contains('goo.gl');

    // Google Maps, Çin içinde GCJ-02 kullanır.
    final system = isBaidu ? CoordSystem.bd09 : CoordSystem.gcj02;

    String? label;
    if (isGoogle) {
      final m = _googlePlaceName.firstMatch(url);
      if (m != null) label = m.group(1)!.replaceAll('+', ' ');
    }
    final params = uri?.queryParameters ?? const <String, String>{};
    label ??= params['name'] ?? params['dname'] ?? params['title'];

    // Amap POI kimliği
    final poi = _amapPoiRe.firstMatch(url)?.group(1) ?? params['poiid'];
    if (isAmap && poi != null && poi.isNotEmpty) {
      // Koordinat da varsa onu tercih et, POI'yi yedek olarak taşı.
      final p = _coordsFromParams(params, lngFirst: true);
      return ParsedLocation(
        lat: p?.lat,
        lng: p?.lng,
        system: system,
        label: label,
        amapPoiId: poi,
      );
    }

    // Google: !3d..!4d.. (yerin kendisi) en doğru olanıdır, sonra @lat,lng (harita merkezi).
    final m3 = _google3d4d.firstMatch(url);
    if (m3 != null) {
      return ParsedLocation(
          lat: double.parse(m3.group(1)!),
          lng: double.parse(m3.group(2)!),
          system: system,
          label: label);
    }

    final p = _coordsFromParams(params, lngFirst: isAmap);
    if (p != null) {
      return ParsedLocation(lat: p.lat, lng: p.lng, system: system, label: label);
    }

    final mAt = _googleAt.firstMatch(url);
    if (mAt != null) {
      return ParsedLocation(
          lat: double.parse(mAt.group(1)!),
          lng: double.parse(mAt.group(2)!),
          system: system,
          label: label);
    }
    return null;
  }

  static GeoPoint? _coordsFromParams(Map<String, String> params,
      {required bool lngFirst}) {
    final lat = double.tryParse(params['lat'] ?? params['dlat'] ?? '');
    final lng = double.tryParse(
        params['lng'] ?? params['lon'] ?? params['dlon'] ?? params['dlng'] ?? '');
    if (lat != null && lng != null) return GeoPoint(lat, lng);

    for (final key in const [
      'position',
      'q',
      'query',
      'll',
      'latlng',
      'destination',
      'daddr',
      'center',
      'location',
      'p',
      'to',
    ]) {
      final v = params[key];
      if (v == null) continue;
      final m = _pairRe.firstMatch(v);
      if (m == null) continue;
      final a = double.parse(m.group(1)!), b = double.parse(m.group(2)!);
      return _ordered(a, b, lngFirstDefault: lngFirst);
    }
    return null;
  }

  static ParsedLocation? _parsePlain(String text) {
    final m = _pairRe.firstMatch(text);
    if (m == null) return null;
    final p = _ordered(double.parse(m.group(1)!), double.parse(m.group(2)!),
        lngFirstDefault: false);
    if (p == null) return null;
    // Çoğu kişi koordinatı Google Maps'ten kopyalar; Çin'de bu GCJ-02'dir.
    // Emin olamadığımız için arayüz kullanıcıya sormalı.
    return ParsedLocation(
        lat: p.lat, lng: p.lng, system: CoordSystem.gcj02, systemIsGuess: true);
  }

  /// İki sayıdan hangisinin enlem hangisinin boylam olduğunu bulur.
  /// Çin'de enlem 18–54, boylam 73–135 aralığında olduğu için ayırt edilebilir.
  static GeoPoint? _ordered(double a, double b, {required bool lngFirstDefault}) {
    bool isLat(double v) => v.abs() <= 90;
    if (!isLat(a) && !isLat(b)) return null;
    if (a.abs() > 60 && b.abs() <= 60) return GeoPoint(b, a);
    if (b.abs() > 60 && a.abs() <= 60) return GeoPoint(a, b);
    if (!isLat(a)) return GeoPoint(b, a);
    if (!isLat(b)) return GeoPoint(a, b);
    return lngFirstDefault ? GeoPoint(b, a) : GeoPoint(a, b);
  }

  static String _safeDecode(String s) {
    try {
      return Uri.decodeFull(s);
    } catch (_) {
      return s;
    }
  }
}
