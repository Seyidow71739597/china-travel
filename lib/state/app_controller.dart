import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/leg.dart';
import '../models/map_layer.dart';
import '../models/place.dart';
import '../models/plan.dart';
import '../models/plan_codes.dart';
import '../models/travel_mode.dart';
import '../services/google_client.dart';
import '../services/leg_cache.dart';
import '../services/link_resolver.dart';
import '../services/location_parser.dart';
import '../services/location_service.dart';
import '../services/photo_service.dart';
import '../services/nav_links.dart';
import '../services/route_planner.dart';
import '../services/sample_places.dart';
import '../services/storage.dart';
import '../services/update_installer.dart';
import '../services/update_service.dart';

/// Google Maps'te yol tarifi linki.
String navigationUrl(Place p, TravelMode mode) =>
    'https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lng}'
    '&travelmode=${mode == TravelMode.walking ? 'walking' : 'driving'}';

/// Ekranların konuştuğu tek nesne.
class AppController extends ChangeNotifier {
  AppController({
    GoogleClient? client,
    LocationService? location,
    String apiKey = const String.fromEnvironment('MAPS_API_KEY'),
    Future<bool> Function()? reachability,
    Storage? storage,
    PhotoService? photos,
    UpdateService? updates,
    UpdateInstaller? installer,
    Future<String> Function()? appVersion,
  })  : _injectedClient = client,
        _updates = updates ?? UpdateService(),
        _installer = installer ?? DeviceUpdateInstaller(),
        _appVersionOf = appVersion ?? _platformVersion,
        _photos = photos ?? DevicePhotoService(),
        _apiKey = apiKey,
        _location = location ?? GeoLocationService(),
        _reachability = reachability,
        _storage = storage ?? Storage();

  static const _uuid = Uuid();
  static const _locationTimeout = Duration(seconds: 30);

  final GoogleClient? _injectedClient;
  final String _apiKey;
  final LocationService _location;
  final Future<bool> Function()? _reachability;
  final Storage _storage;
  final PhotoService _photos;
  final UpdateService _updates;
  final UpdateInstaller _installer;
  final Future<String> Function() _appVersionOf;
  final LegCache _cache = LegCache();

  static Future<String> _platformVersion() async => (await PackageInfo.fromPlatform()).version;

  GoogleClient? _builtClient;
  String? _builtFor;

  List<Place> places = [];
  RoutePlan? plan;
  /// Sabit: araba, tek liste (ayarlar ekranında yalnızca dil var).
  final PlanSettings settings = const PlanSettings();
  String localeCode = 'tk';
  MapLayer mapLayer = MapLayer.normal;
  bool planning = false;

  // --- Güncelleme (Ayarlar) ---
  /// Yüklü sürüm («1.0.0»); okunamazsa boş.
  String appVersion = '';
  bool checkingUpdate = false;
  UpdateResult? update;

  /// İndirme sürüyorsa 0..1; yoksa null.
  double? downloadProgress;
  bool downloadFailed = false;

  /// null = henüz bilinmiyor.
  bool? online;
  AppError? lastError;

  bool get hasApiKey => _client != null;

  GoogleClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (_apiKey.isEmpty) return null;
    if (_builtFor != localeCode) {
      _builtClient = GoogleClient(key: _apiKey, languageCode: localeCode == 'tk' ? 'ru' : localeCode);
      _builtFor = localeCode;
    }
    return _builtClient;
  }

  Place? placeById(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> load() async {
    places = await _storage.loadPlaces();
    plan = await _storage.loadPlan();
    final loc = await _storage.loadSetting('locale');
    localeCode = loc == 'ru' ? 'ru' : 'tk';
    final layer = await _storage.loadSetting('map_layer');
    mapLayer = layer == MapLayer.satellite.name ? MapLayer.satellite : MapLayer.normal;
    await _cache.load();
    notifyListeners();
  }

  /// Yüklü sürümü okur (load'dan ayrı: test ortamında platform kanalı yanıt vermez).
  Future<void> loadAppVersion() async {
    try {
      appVersion = await _appVersionOf();
    } catch (_) {
      appVersion = '';
    }
    notifyListeners();
  }

  /// GitHub'daki son sürümü sorar (yalnızca Ayarlar butonuyla).
  Future<void> checkUpdate() async {
    if (checkingUpdate) return;
    checkingUpdate = true;
    notifyListeners();
    if (appVersion.isEmpty) await loadAppVersion();
    update = await _updates.check(appVersion);
    checkingUpdate = false;
    notifyListeners();
  }

  /// Yeni APK'yı indirir ve kurulum ekranını açar; indirme sürerken yeni basış yok sayılır.
  Future<void> installUpdate() async {
    final info = update?.info;
    final p = downloadProgress;
    if (info == null || (p != null && p < 1)) return;
    downloadFailed = false;
    downloadProgress = 0;
    notifyListeners();
    try {
      await for (final v in _installer.install(info.apkUrl)) {
        downloadProgress = v;
        notifyListeners();
      }
      downloadProgress = 1;
    } catch (_) {
      downloadFailed = true;
      downloadProgress = null;
    }
    notifyListeners();
  }

  // --- Ayarlar ---

  Future<void> setLocale(String code) async {
    localeCode = code == 'ru' ? 'ru' : 'tk';
    await _storage.saveSetting('locale', localeCode);
    notifyListeners();
  }

  Future<void> setMapLayer(MapLayer layer) async {
    mapLayer = layer;
    await _storage.saveSetting('map_layer', layer.name);
    notifyListeners();
  }

  Future<void> checkOnline() async {
    if (kIsWeb) {
      online = true;
    } else {
      online = await (_reachability ?? GoogleClient(key: '').reachable)();
    }
    notifyListeners();
  }

  // --- Yerler ---

  Future<void> addPlace(Place p) async {
    places = [...places, p];
    await _placesChanged();
  }

  /// Gidildi işaretini değiştirir; plan silinmez (yeniden hesapta kalanlar sıralanır).
  Future<void> toggleVisited(String id) async {
    final p = placeById(id);
    if (p != null) await updatePlace(p.copyWith(visited: !p.visited));
  }

  Future<void> addPhoto(String id, PhotoSource source) async {
    final paths = await _photos.pick(source);
    final p = placeById(id);
    if (paths.isEmpty || p == null) return;
    await updatePlace(p.copyWith(photos: [...p.photos, ...paths]));
  }

  Future<void> removePhoto(String id, String path) async {
    final p = placeById(id);
    if (p == null) return;
    await updatePlace(p.copyWith(photos: p.photos.where((x) => x != path).toList()));
    await _photos.delete(path);
  }

  /// Ad, not, kategori, site, gidildi ve fotoğraf planı bozmaz; koordinat ya da süre değişirse plan silinir.
  Future<void> updatePlace(Place p) async {
    final old = placeById(p.id);
    places = [for (final x in places) x.id == p.id ? p : x];
    if (old != null && old.lat == p.lat && old.lng == p.lng && old.visitMinutes == p.visitMinutes) {
      await _storage.savePlaces(places);
      notifyListeners();
    } else {
      await _placesChanged();
    }
  }

  Future<void> removePlace(String id) async {
    places = places.where((p) => p.id != id).toList();
    await _placesChanged();
  }

  /// Silinen yeri eski sırasına geri koyar (Yzyna al).
  Future<void> restorePlace(Place p, int index) async {
    final list = [...places]..insert(index.clamp(0, places.length), p);
    places = list;
    await _placesChanged();
  }

  Future<void> clearPlaces() async {
    places = [];
    await _placesChanged();
  }

  /// Deneme için farklı şehirlerden 6 yer ekler.
  Future<void> addSamplePlaces() async {
    places = [
      ...places,
      for (final (name, lat, lng, cat) in kSamplePlaces)
        Place(id: _uuid.v4(), name: name, lat: lat, lng: lng, category: cat),
    ];
    await _placesChanged();
  }

  /// [newIndex]: öğe çıkarıldıktan sonraki yeri (onReorderItem anlamı).
  Future<void> reorderPlaces(int oldIndex, int newIndex) async {
    final list = [...places];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), item);
    places = list;
    await _placesChanged();
  }

  Future<void> _placesChanged() async {
    await _storage.savePlaces(places);
    await _clearPlan();
  }

  Future<void> _clearPlan() async {
    plan = null;
    await _storage.savePlan(null);
    notifyListeners();
  }

  // --- Yer ekleme yardımcıları ---

  Future<List<PlaceCandidate>> search(String q) async {
    final c = _client;
    if (c == null || q.trim().isEmpty) return [];
    try {
      lastError = null;
      return await c.searchText(q.trim());
    } catch (e) {
      lastError = _errorFor(e);
      notifyListeners();
      return [];
    }
  }

  Place placeFromCandidate(PlaceCandidate c, PlaceCategory category) => Place(
        id: _uuid.v4(),
        name: c.name,
        address: c.address,
        lat: c.lat,
        lng: c.lng,
        category: category,
      );

  /// Kısa linkler açılır; koordinat sistemi tahminse arayüz sorar ve
  /// cevaba göre [placeFromParsed] çağrılır.
  Future<ParsedLocation?> parseInput(String text) async {
    var input = text;
    final url = LocationParser.extractUrl(text);
    if (url != null && LocationParser.isShortLink(url)) {
      try {
        input = await LinkResolver.resolve(url);
      } catch (_) {
        // açılamadı; orijinal metinle devam
      }
    }
    return LocationParser.parse(input);
  }

  /// Ad bilinmiyorsa boş bırakılır.
  Future<Place?> placeFromParsed(ParsedLocation loc) async {
    final p = loc.toGcj02();
    if (p == null) return null;
    return Place(id: _uuid.v4(), name: loc.label ?? '', lat: p.lat, lng: p.lng);
  }

  /// Haritada basılı tutulan noktadan yer (GCJ-02).
  Place placeFromMap(LatLng gcj) => Place(
        id: _uuid.v4(),
        name: '${gcj.$1.toStringAsFixed(5)}, ${gcj.$2.toStringAsFixed(5)}',
        lat: gcj.$1,
        lng: gcj.$2,
      );

  // --- Plan ---

  String _signature() => [
        for (final p in places) '${p.id}:${p.lat}:${p.lng}:${p.visitMinutes}:${p.visited}',
        settings.toJson().toString(),
      ].join('|');

  Future<void> planRoute() async {
    if (planning) return;
    if (places.isEmpty) {
      lastError = AppError.noPlaces;
      notifyListeners();
      return;
    }
    final remaining = places.where((p) => !p.visited).toList();
    if (remaining.isEmpty) {
      lastError = AppError.allVisited;
      notifyListeners();
      return;
    }
    planning = true;
    lastError = null;
    notifyListeners();
    final sig = _signature();
    try {
      // İzin sorusu cevapsız kalırsa sonsuza kadar bekleme.
      final start = await _location.current().timeout(_locationTimeout, onTimeout: () => null);
      final result = await RoutePlanner(client: _client, cache: _cache).plan(remaining, start, settings);
      if (_signature() == sig) {
        plan = result;
        await _storage.savePlan(result);
      }
    } catch (e) {
      lastError = _errorFor(e);
    } finally {
      planning = false;
      notifyListeners();
    }
  }

  AppError _errorFor(Object e) {
    if (e is GoogleException) {
      if (e.isQuota) return AppError.quotaExceeded;
      if (e.isKey) return AppError.invalidKey;
      return AppError.other;
    }
    return AppError.network;
  }

  // --- Dış uygulamalar ---

  /// Planı sırayla Google Maps'te açan linkler (9 ara duraktan fazlası parçalara bölünür).
  List<String> dayRouteLinks() {
    final p = plan;
    if (p == null) return const [];
    final stops = [
      for (final d in p.days)
        for (final s in d.stops)
          if (placeById(s.placeId) case final place?) (place.lat, place.lng),
    ];
    return dayRouteUrls(p.start, stops, p.settings.mode);
  }

  Future<void> openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> openNavigation(Place p) =>
      launchUrl(Uri.parse(navigationUrl(p, settings.mode)), mode: LaunchMode.externalApplication);
}
