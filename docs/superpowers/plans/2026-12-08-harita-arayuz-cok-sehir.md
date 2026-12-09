# Harita Merkezli Arayüz + Çok Şehirli Gezi — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tek şehirli, arayüzü olmayan planlayıcıyı çok şehirli, Rusça/Türkmence, tamamen harita (Amap JS API 2.0, 2D/3D) üzerinde çalışan bir Android uygulamasına çevirmek.

**Architecture:** Model `Trip → CityStop → (hotel, places, plan)` + `InterCityInfo` olur. Mevcut `TripPlanner` mantığı şehir başına aynen çalışır. Servisler Türkçe metin değil enum/yapı döndürür, çeviri arayüzde (ARB) yapılır. Harita bir WebView içinde yerel HTML + Amap JS API 2.0'dır. Flutter ile JSON mesajlarla konuşur. Ekranlar yalnızca `AppController` ile konuşur.

**Tech Stack:** Flutter 3.47 / Dart 3.13, provider, shared_preferences, http, url_launcher, uuid, webview_flutter, flutter_localizations + gen_l10n (intl).

**Spec:** `docs/superpowers/specs/2026-12-08-harita-arayuz-cok-sehir-design.md` (referans görseller `docs/superpowers/specs/ref/`)

## Global Constraints

- Arayüzde Türkçe metin kalmaz. Diller: `ru` (varsayılan) ve `tk` (Latin). Kod yorumları Türkçe kalabilir.
- Uygulama içi tüm koordinatlar GCJ-02. Dönüşümler `lib/services/geo.dart` içinde.
- Ekranlar (`lib/ui/**`) servisleri doğrudan çağırmaz, yalnızca `AppController` kullanır. İstisna: saf biçimlendirme yardımcıları ve harita köprüsünün mesaj kurucuları.
- Amap boş alanları `[]` döndürebilir: her ayrıştırmada `_str` / `_num` kullanılır.
- Anahtarlar APK'ya gömülmez:
  - Web Servisi anahtarı, JS API anahtarı ve güvenlik kodu Ayarlar'dan girilir, `shared_preferences`'ta saklanır.
- Harita stilleri: koyu `amap://styles/darkblue`, açık `amap://styles/normal`.
  - 3D'de `viewMode:'3D'`, `pitch: 50`. 2D'de `pitch: 0`, döndürme kapalı.
- Renkler:
  - koyu zemin `#0B1220`, koyu panel `#111A2E`,
  - ana renk `#2563EB`, rota/önerilen `#22C55E`.
  - Köşeler: kartta 24 px, butonda 16 px.
- Şehirler arası uçak süresi: mesafe < 400 km ise uçak yok. Varsa süre = kuş uçuşu km / 700 × 60 + 30 + 180 dk.
  - Önerilen seçenek: kapıdan kapıya en kısa süre. Trene +60 dk eklenir. 8 saatten uzun araba yolculuğu önerilmez.
- Şehirler arası tren sorgusu "yarın 08:00" (`date`=yarın `yyyy-MM-dd`, `time`=`08:00`) ile yapılır. Saatler "örnek" notuyla gösterilir.
- Bilet linkleri:
  - `https://www.trip.com/trains/`, `https://www.trip.com/flights/`,
  - `https://www.12306.cn/`, `https://www.qunar.com/`.
- Polyline'lar en fazla 200 noktaya sadeleştirilir; ilk ve son nokta korunur.
- Font: Android'in varsayılan Roboto fontu kullanılır. Kiril ve Türkmen Latin harflerini destekliyor, internet gerektirmiyor. Spec'teki "Inter/Manrope gömülü" maddesinin amacı da buydu.
- Her görevin sonunda `flutter analyze` → `No issues found!` ve `flutter test` → `All tests passed!` olmalı.
- Proje git deposu değil. Kullanıcı Görev 0'ı onaylarsa her görev sonunda commit atılır. Onaylamazsa "Commit" adımları atlanır.

## Review Focus

1. **Anahtarsız ilk açılış** (hiçbir anahtar yok, gezi yok): Uygulama çökmeden açılmalı, haritanın yerinde "harita anahtarı girin" kartı görünmeli. Gezi oluşturma, şehir ekleme (sabit listeden) ve yer ekleme (link/koordinat) çalışmalı, plan tahmini sürelerle hesaplanmalı. → Görev 5 ve Görev 8 testleri.
2. **Otelsiz ve tek yerli şehir; yersiz şehir:**
   - Otel yoksa ve tek yer varsa plan 1 gün ve 1 durak olmalı.
   - Yersiz şehir planda atlanmalı, hata vermemeli.
   - Bu şehir için şehirler arası uç nokta merkez koordinatı olmalı; merkez de yoksa o çift atlanmalı.
   → Görev 3, 5 ve 6 testleri.
3. **Amap trende sonuç döndürmedi / şehirler arası transit hatası:** "Tren bulunamadı" gösterilmeli, uçak ve araba yine hesaplanmalı, plan iptal olmamalı. → Görev 4 testi.
4. **Plan hesaplanırken kullanıcının şehir/yer değiştirmesi:** `planTrip` biterken eski trip'in üzerine yazıp kullanıcının değişikliğini silmemeli. Sonuç, plan başladığındaki şehir listesi hâlâ aynıysa yazılmalı. → Görev 5 testi.
5. **Bozuk/eski kayıt** (`trips_v1` dolu, `trips_v2` yok ya da bozuk JSON): Uygulama boş listeyle açılmalı, çökmemeli. → Görev 1 testi.

---

## Dosya yapısı

```
lib/
  models/
    place.dart            + poiId, photoUrl, customName, displayName
    leg.dart              steps:List<String> → transitSteps:List<TransitStep>; + polyline
    transit_step.dart     YENİ: TransitStep, TransitKind
    city_stop.dart        YENİ: CityStop
    inter_city.dart       YENİ: InterCityInfo, InterCityMode
    trip.dart             Trip: hotel/places/plan → cities + interCity; TripPlan.warnings → List<PlanWarning>
    plan_codes.dart       YENİ: PlanWarning, PlanPhase, AppError enum'ları
    travel_mode.dart      Türkçe label kaldırılır
  services/
    polyline.dart         YENİ: decodeAmapPolyline, simplifyPolyline
    amap_client.dart      polyline, yapılandırılmış transit, tarih/saat, foto, searchDistrict; messageTr kaldırılır
    estimator.dart        tahmini leg'e düz çizgi polyline
    matrix_builder.dart   ProgressCallback(PlanPhase,…), warnings → PlanWarning
    trip_planner.dart     plan(Trip) → planCity(CityStop, Trip)
    inter_city_planner.dart  YENİ: estimateFlight, recommend, endpoint, compute
    china_cities.dart     YENİ: büyük şehirlerin sabit listesi (zh/ru/tk ad)
    storage.dart          trips_v2, ayar anahtarları
    leg_cache.dart        anahtar leg_cache_v2
  state/
    app_controller.dart   şehirler, ayarlar, hatalar, planTrip çok şehir
  l10n/
    app_ru.arb, app_tk.arb
  ui/
    app.dart              MaterialApp, tema, dil, fallback delegeler
    theme.dart            koyu/açık ThemeData
    labels.dart           enum → çevrilmiş metin, süre/saat biçimleme
    map/
      map_bridge.dart     saf: domain → JS mesaj JSON'u; JS mesajı → MapEvent
      amap_map_view.dart  WebView widget'ı
    home/
      home_screen.dart    harita + üst çubuk + çipler + kartlar + alt menü
      stop_card.dart
    panels/
      stop_detail_sheet.dart
      inter_city_sheet.dart
      add_place_sheet.dart
      plan_settings_sheet.dart
    drawer/trips_drawer.dart
    settings/settings_screen.dart
assets/map/map.html
l10n.yaml
test/
  models_test.dart, polyline_test.dart, amap_client_test.dart, trip_planner_test.dart,
  inter_city_test.dart, app_controller_test.dart, map_bridge_test.dart, ui_smoke_test.dart
  (mevcut location_test.dart, route_optimizer_test.dart korunur)
```

---

### Task 0: Git deposu (kullanıcı onayı gerekir)

- [ ] **Adım 1:** Kullanıcı onay verdiyse proje kökünde `git init`, mevcut durumu `chore: başlangıç durumu` mesajıyla commit et. `.gitignore` zaten var; `build/`, `.dart_tool/` dışarıda kalmalı (`git status` ile kontrol et).

---

### Task 1: Model katmanı

**Files:**
- Create: `lib/models/transit_step.dart`, `lib/models/city_stop.dart`, `lib/models/inter_city.dart`, `lib/models/plan_codes.dart`
- Modify: `lib/models/place.dart`, `lib/models/leg.dart`, `lib/models/trip.dart`, `lib/models/travel_mode.dart`, `lib/services/storage.dart`, `lib/services/leg_cache.dart`
- Test: `test/models_test.dart`

**Interfaces:**
- Produces:
  - `enum TransitKind { subway, bus, rail }`
  - `class TransitStep { TransitKind kind; String line; String from; String to; int? stops; String? departTime; String? arriveTime; toJson(); fromJson() }`
    - Saatler Amap'ten geldiği gibi ham metin olarak saklanır.
  - `typedef LatLng = (double lat, double lng);` — `lib/models/leg.dart` içinde.
  - `Leg`: `steps` alanı kaldırılır. Yerine `List<TransitStep> transitSteps` (varsayılan `const []`) ve `List<LatLng> polyline` (varsayılan `const []`) gelir.
    - JSON'da polyline `[[lat,lng],...]` biçiminde saklanır.
  - `Place`: yeni alanlar `String? poiId`, `String? photoUrl`, `String customName` (varsayılan `''`).
    - `String get displayName => customName.isNotEmpty ? customName : name;`
    - `copyWith` ve JSON bu alanları içerir.
  - `class CityStop { String id; String cityName; String? cityCode; double? centerLat; double? centerLng; Place? hotel; List<Place> places; TripPlan? plan; }`
    - Metotlar: `copyWith({... bool clearHotel, bool clearPlan})`, `placeById(String)`, `toJson()`, `fromJson()`.
    - Getter `LatLng? get center`.
  - `enum InterCityMode { train, flight, driving }`
  - `class InterCityInfo { String fromCityId; String toCityId; int straightM; Leg? train; Leg? driving; int? flightSec; InterCityMode? recommended; toJson(); fromJson() }`
  - `Trip { String id; String name; List<CityStop> cities; List<InterCityInfo> interCity; TravelMode optimizeBy; bool returnToHotelDaily; double? dailyHours; int dayStartMinute; }`
    - Eski `hotel`, `places`, `plan` alanları kaldırılır.
    - Metotlar: `copyWith({..., List<CityStop>? cities, List<InterCityInfo>? interCity, bool clearInterCity})`, `cityById(String)`.
  - `enum PlanWarning { noApiKey, quotaExceeded, connectionError, apiError }`
  - `enum PlanPhase { cityInfo, drivingMatrix, transitMatrix, ordering, legDetails, interCity }`
  - `enum AppError { invalidKey, quotaExceeded, network, noPlaces, other }`
  - `TripPlan.warnings` türü `List<PlanWarning>` olur. JSON'da enum adları saklanır; bilinmeyen ad okunurken atlanır.
  - `TravelModeLabel` extension'ı silinir (Türkçe metin).
  - `Storage`:
    - Gezi anahtarı `trips_v2` olur. Okuma hatasında (bozuk JSON, tip hatası) `[]` döner.
    - Genel ayar metotları: `Future<String?> loadSetting(String key)`, `Future<void> saveSetting(String key, String? value)` (null/boş → sil).
    - Mevcut `loadAmapKey/saveAmapKey` korunur.
  - `LegCache._prefsKey = 'leg_cache_v2'`.

- [ ] **Adım 1: Başarısız testleri yaz** (`test/models_test.dart`):

```dart
test('Trip JSON gidiş-dönüş: şehirler, otel, plan, şehirlerarası', () {
  final trip = sampleTrip(); // 2 CityStop; birinde otel + 2 yer + 1 günlük plan
  //   (leg'de polyline 3 nokta ve 1 rail TransitStep departTime '0700'),
  //   1 InterCityInfo (train dolu, flightSec 18120, recommended train)
  final back = Trip.fromJson(jsonDecode(jsonEncode(trip.toJson())));
  expect(jsonEncode(back.toJson()), jsonEncode(trip.toJson()));
  expect(back.cities[0].plan!.days[0].legs[0].driving!.polyline.length, 3);
  expect(back.interCity.single.recommended, InterCityMode.train);
});
test('Place.displayName özel ad varsa onu döndürür', () {
  const p = Place(id: '1', name: '故宫', lat: 39.9, lng: 116.4, customName: 'Запретный город');
  expect(p.displayName, 'Запретный город');
  expect(p.copyWith(customName: '').displayName, '故宫');
});
test('TripPlan bilinmeyen uyarı adını atlar', () {
  final j = {'optimizeBy': 'driving', 'days': [], 'createdAt': '2026-12-08T00:00:00.000', 'warnings': ['quotaExceeded', 'eskiTurkceMetin']};
  expect(TripPlan.fromJson(j).warnings, [PlanWarning.quotaExceeded]);
});
test('Storage bozuk trips_v2 içinde boş liste döner', () async {
  SharedPreferences.setMockInitialValues({'trips_v2': '{bozuk', 'trips_v1': '[]'});
  expect(await Storage().loadTrips(), isEmpty);
});
```

- [ ] **Adım 2:** `flutter test test/models_test.dart` → derleme hatasıyla FAIL.
- [ ] **Adım 3:** Yukarıdaki arayüzleri uygula. Derleme hatası veren eski kullanımlar (`trip.hotel`, `leg.steps`, `messageTr` vb.) servis ve controller dosyalarında Görev 2–6'da düzeltilecek. Bu görevde analyzer'ın temiz çıkması için en az değişiklik yap:
  - `trip_planner.dart` ve `app_controller.dart` içinde yeni modele göre derlenen geçici düzeltmeler yapılabilir. Görev 3 ve 6 bunları baştan yazar.
  - Mevcut `test/route_optimizer_test.dart` ve `test/location_test.dart` geçmeye devam etmeli.
- [ ] **Adım 4:** `flutter test` → hepsi PASS. `flutter analyze` → temiz.
- [ ] **Adım 5: Commit** — `feat(model): çok şehirli gezi modeli, polyline ve yapılandırılmış transit adımları`

---

### Task 2: Amap istemcisi — polyline, yapılandırılmış transit, foto, şehir arama

**Files:**
- Create: `lib/services/polyline.dart`
- Modify: `lib/services/amap_client.dart`, `lib/services/estimator.dart`
- Test: `test/polyline_test.dart`, `test/amap_client_test.dart`

**Interfaces:**
- Consumes: Görev 1'deki `Leg`, `TransitStep`, `LatLng`.
- Produces:
  - `List<LatLng> decodeAmapPolyline(String? s)`: Girdi `"lng,lat;lng,lat"` biçiminde. Bozuk parçalar atlanır, `null`/boş girdi `[]` döner.
  - `List<LatLng> simplifyPolyline(List<LatLng> pts, {int max = 200})`: Eşit aralıkla seyreltir; ilk ve son nokta her zaman korunur.
  - `AmapClient.drivingRoute` / `walkingRoute` / `transitRoute`, `Leg.polyline` alanını doldurur:
    - araba/yürüyüş: `paths[0].steps[].polyline` birleştirilip sadeleştirilir,
    - transit: `segments[].walking.steps[].polyline` + `bus.buslines[0].polyline`.
      Railway segmentinde polyline yok, `departure_stop.location → arrival_stop.location` düz çizgi kullanılır.
  - `transitRoute(Place from, Place to, {DateTime? at})`: `at` verilirse `date`=`yyyy-MM-dd`, `time`=`HH:mm` parametreleri eklenir. `transitSteps` doldurulur:
    - metro/otobüs: `kind` = `subway` (`type` "地铁" içeriyorsa) ya da `bus`; `stops` = `via_num + 1`.
    - railway: `kind` = `rail`, `line` = `trip` (yoksa `name`), `departTime` = `departure_stop.time`, `arriveTime` = `arrival_stop.time`.
  - `PlaceCandidate` + `String? photoUrl`. `searchPlaces` ve `placeDetail`, `extensions=all` ile çağrılır ve `photos[0].url` okunur.
  - `class CityCandidate { String name; String? cityCode; String? adcode; double lat; double lng; }`
  - `Future<List<CityCandidate>> searchDistrict(String keyword)`: `/v3/config/district`, `keywords`, `subdistrict=0`. `districts[]` içinden `level` = `city` ya da `province` olanlar alınır (Pekin/Şanghay gibi doğrudan yönetilen şehirler `province` seviyesinde gelir). `center` → lat/lng.
  - `AmapException.messageTr` silinir. Yerine kullanılacak getter'lar: `isInvalidKey`, `isQuotaExceeded`, `isQps`.
  - `Estimator.estimate` sonucuna `polyline: [(a.lat,a.lng),(b.lat,b.lng)]` eklenir.

- [ ] **Adım 1: Başarısız testleri yaz.** `test/polyline_test.dart`:

```dart
test('decodeAmapPolyline lng,lat sırasını lat,lng çevirir ve bozukları atlar', () {
  expect(decodeAmapPolyline('116.1,39.9;116.2,39.8;x,y'), [(39.9, 116.1), (39.8, 116.2)]);
  expect(decodeAmapPolyline(null), isEmpty);
});
test('simplifyPolyline en fazla 200 nokta, uçlar korunur', () {
  final pts = [for (var i = 0; i < 1000; i++) (i.toDouble(), 0.0)];
  final s = simplifyPolyline(pts);
  expect(s.length, lessThanOrEqualTo(200));
  expect(s.first, pts.first);
  expect(s.last, pts.last);
});
```

`test/amap_client_test.dart`: `package:http/testing.dart` `MockClient` ile sabit JSON gövdeleri döndür, `minInterval: Duration.zero` ver.

```dart
test('transitRoute tren segmentini saatlerle ayrıştırır ve date/time gönderir', () async {
  // MockClient isteği yakalar; railway segmenti: trip 'G1', departure_stop {name:'北京南', time:'0700', location:'116.37,39.86'},
  // arrival_stop {name:'上海虹桥', time:'1128', location:'121.32,31.19'}; buslines: [] (boş liste!)
  final leg = await client.transitRoute(beijing, shanghai, at: DateTime(2026, 12, 9, 8));
  expect(captured.queryParameters['date'], '2026-12-09');
  expect(captured.queryParameters['time'], '08:00');
  final rail = leg!.transitSteps.single;
  expect((rail.kind, rail.line, rail.departTime, rail.arriveTime), (TransitKind.rail, 'G1', '0700', '1128'));
  expect(leg.polyline, [(39.86, 116.37), (31.19, 121.32)]);
});
test('drivingRoute adım polylinelarını birleştirir', ...); // 2 step → 4 nokta
test('searchPlaces photos[0].url okur, photos [] ise null', ...);
test('searchDistrict 北京 province seviyesini kabul eder, citycode ve center döner', ...);
```

- [ ] **Adım 2:** `flutter test test/polyline_test.dart test/amap_client_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula. `messageTr` kullanan yerleri (`matrix_builder`, `trip_planner`, `app_controller`) derlenecek şekilde geçici olarak düzelt; Görev 3 ve 6 kalıcı halini yazar.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz.
- [ ] **Adım 5: Commit** — `feat(amap): polyline, tren saatleri, foto ve şehir arama`

---

### Task 3: Şehir başına planlama ve kodlu uyarılar

**Files:**
- Modify: `lib/services/matrix_builder.dart`, `lib/services/trip_planner.dart`
- Test: `test/trip_planner_test.dart`

**Interfaces:**
- Consumes: `CityStop`, `Trip`, `PlanWarning`, `PlanPhase` (Görev 1); istemci (Görev 2).
- Produces:
  - `typedef ProgressCallback = void Function(PlanPhase phase, int done, int total);`
  - `CostMatrix.warnings` türü `List<PlanWarning>` olur.
  - `TripPlanner.planCity(CityStop city, Trip settings, {ProgressCallback? onProgress}) → Future<CityStop>`:
    - Bugünkü `plan(Trip)` mantığını `city.hotel` / `city.places` ve `settings.optimizeBy/returnToHotelDaily/dailyHours/dayStartMinute` ile çalıştırır.
    - Plan dolu, şehir kodları tamamlanmış `CityStop` döndürür.
    - `places` boşsa `ArgumentError` fırlatır.
  - Uyarı eşlemesi:
    - anahtar yok → `noApiKey`,
    - `isQuotaExceeded` → `quotaExceeded`,
    - diğer `AmapException` → `apiError`,
    - diğer hatalar → `connectionError`.
  - Eski `TripPlanner.plan(Trip)` silinir.

- [ ] **Adım 1: Başarısız testleri yaz** (istemci `null` → tahmin yolu, ağ yok):

```dart
test('anahtarsız planCity: tahmini plan, noApiKey uyarısı, düz polyline', () async {
  final city = CityStop(id: 'c', cityName: '北京市', hotel: hotel, places: [p1, p2, p3]);
  final out = await TripPlanner(client: null, cache: LegCache()).planCity(city, Trip(id: 't', name: 'x'));
  expect(out.plan!.warnings, contains(PlanWarning.noApiKey));
  final leg = out.plan!.days.first.legs.first.driving!;
  expect(leg.estimated, isTrue);
  expect(leg.polyline.length, 2);
  expect(out.plan!.days.expand((d) => d.stops).map((s) => s.placeId).toSet(), {p1.id, p2.id, p3.id});
});
test('otelsiz tek yerli şehir: 1 gün, 1 durak, 0 leg', () async { ... });
test('ilerleme fazları PlanPhase olarak bildirilir', () async {
  // onProgress kaydedilir; ordering ve legDetails fazları görülmeli
});
```

  `LegCache` testte `SharedPreferences.setMockInitialValues({})` ile kullanılır.
- [ ] **Adım 2:** `flutter test test/trip_planner_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz.
- [ ] **Adım 5: Commit** — `feat(planner): şehir başına planlama, kodlu uyarı ve fazlar`

---

### Task 4: Şehirler arası hesap

**Files:**
- Create: `lib/services/inter_city_planner.dart`
- Test: `test/inter_city_test.dart`

**Interfaces:**
- Consumes: `CityStop`, `InterCityInfo`, `InterCityMode` (Görev 1); `AmapClient.transitRoute(at:)`, `drivingRoute` (Görev 2); `LegCache`; `haversineMeters` (geo.dart).
- Produces:
  - `class InterCityPlanner { InterCityPlanner({required AmapClient? client, required LegCache cache, DateTime Function()? now}); }`
  - `static Place? endpoint(CityStop c)`: Öncelik `hotel`, sonra `center` (cityCode ile sentetik `Place`, id = `'center-${c.id}'`), sonra yerlerin ortalaması. Hiçbiri yoksa `null`.
  - `static int? estimateFlightSec(int straightM)`: `< 400000` ise `null`. Değilse `((straightM/1000)/700*60 + 30 + 180)` dakika × 60, yuvarlanır.
  - `static InterCityMode? recommend({int? trainSec, int? flightSec, int? drivingSec})`:
    - Karşılaştırılan süreler: `trainSec + 3600`, `flightSec`, `drivingSec` (8 saati aşan araba hariç).
    - En küçük süre kazanır. Eşitlikte sıra tren > uçak > araba. Hiçbiri yoksa `null`.
  - `Future<InterCityInfo?> compute(CityStop a, CityStop b)`:
    - İki uç noktadan biri yoksa `null` döner.
    - Tren: `transitRoute(at: yarın 08:00)`. Hata ya da `null` → `train = null`.
      Sonuçta `rail` türünde adım yoksa da `train = null` olur, çünkü şehir içi otobüs tren değildir.
    - Araba: `drivingRoute`; hata → `null`.
    - Anahtar yoksa: tren `null`, araba `Estimator.estimate(…, driving)`.
    - Sonuçlar önbelleğe yazılır, önbellekte varsa oradan okunur.

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
test('estimateFlightSec', () {
  expect(InterCityPlanner.estimateFlightSec(399999), isNull);
  expect(InterCityPlanner.estimateFlightSec(1070000), ((1070 / 700 * 60 + 210) * 60).round());
});
test('recommend: kapıdan kapıya en kısa; uzun araba hariç; eşitlikte tren', () {
  expect(InterCityPlanner.recommend(trainSec: 4 * 3600, flightSec: 6 * 3600, drivingSec: 12 * 3600), InterCityMode.train);
  expect(InterCityPlanner.recommend(trainSec: null, flightSec: null, drivingSec: 9 * 3600), isNull);
  expect(InterCityPlanner.recommend(trainSec: 3600, flightSec: 7200), InterCityMode.train);
  expect(InterCityPlanner.recommend(trainSec: 12 * 3600, flightSec: 5 * 3600, drivingSec: 7 * 3600), InterCityMode.flight);
});
test('endpoint önceliği: otel > merkez > yer ortalaması > null', () { ... });
test('transit hatası treni null yapar, araba ve uçak yine dolu', () async {
  // MockClient: transit isteğine status 0 / info 'UNKNOWN', driving isteğine geçerli yanıt
  final info = await planner.compute(beijingCity, shanghaiCity);
  expect(info!.train, isNull);
  expect(info.driving, isNotNull);
  expect(info.flightSec, isNotNull);
});
test('anahtarsız compute: tahmini araba, tren null', () async { ... });
```

- [ ] **Adım 2:** `flutter test test/inter_city_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz.
- [ ] **Adım 5: Commit** — `feat(intercity): tren/uçak/araba karşılaştırması ve öneri`

---

### Task 5: AppController — şehirler, ayarlar, çok şehirli plan

**Files:**
- Create: `lib/services/china_cities.dart`
- Modify: `lib/state/app_controller.dart`
- Test: `test/app_controller_test.dart`

**Interfaces:**
- Consumes: Görev 1, 2, 4 ve 5'te üretilen her şey.
- Produces (ekranların kullanacağı API; mevcut tek şehirli metotlar bunlarla değişir):
  - `china_cities.dart`: `class KnownCity { String zh; String ru; String tk; }` ve `const List<KnownCity> kChinaCities`.
    - Yaklaşık 40 büyük şehir: Пекин/Pekin 北京, Шанхай/Şanhaý 上海, Гуанчжоу 广州, Шэньчжэнь 深圳, Сиань 西安, Чэнду 成都, Чунцин 重庆, Ханчжоу 杭州, Гуйлинь 桂林, Урумчи 乌鲁木齐 vb.
    - Sadece adlar yazılır; şehir kodu ve merkez koordinatı Amap'ten alınır, uydurulmaz.
  - Durum alanları:
    - `List<Trip> trips`, `String? selectedTripId`, `Trip? get selectedTrip`,
    - `String? amapKey`, `String? jsKey`, `String? jsSecurityCode`,
    - `String localeCode` (`'ru'` | `'tk'`, varsayılan `'ru'`),
    - `MapStyle mapStyle` (`enum MapStyle { dark, light }`, varsayılan `dark`),
    - `bool get hasMapKeys`,
    - `PlanProgress? progress` (`PlanPhase phase`, `String? cityName`, `done`, `total`),
    - `AppError? lastError`.
  - Ayarlar (hepsi `Storage.saveSetting` ile saklanır, `load()` hepsini okur):
    - `setAmapKey(String?)`, `Future<AppError?> testAmapKey()`,
    - `setJsKeys(String? key, String? securityCode)`,
    - `setLocale(String code)`, `setMapStyle(MapStyle)`, `selectTrip(String? id)`.
  - Geziler:
    - `createTrip(String name)` → oluşturulan gezi seçili olur,
    - `renameTrip`, `deleteTrip`,
    - `updateTripSettings(String tripId, {TravelMode? optimizeBy, double? dailyHours, bool singleDay = false, int? dayStartMinute, bool? returnToHotelDaily})` → tüm şehir planlarını ve `interCity`'yi siler,
    - `String exportTrip(String tripId)`, `Future<void> importTrip(String json)` (yeni id verir).
  - Şehirler:
    - `Future<List<CityCandidate>> searchCity(String text)`:
      - `kChinaCities` içinde ru/tk/zh adına göre büyük-küçük harf duyarsız `contains` araması yapılır.
      - Anahtar varsa eşleşen zh adlarıyla ve ham metinle `searchDistrict` çağrılır.
      - Anahtar yoksa listeden `CityCandidate(name: zh, lat: 0, lng: 0)` döner ve merkez `null` kaydedilir.
    - `addCity(String tripId, CityCandidate c)`, `removeCity(String tripId, String cityId)`, `reorderCities(String tripId, int oldIndex, int newIndex)`.
    - Bu üçü `interCity`'yi siler.
  - Yerler:
    - `addPlace` / `updatePlace` / `removePlace(String tripId, String cityId, …)` ve `setHotel(String tripId, String cityId, Place?)`.
    - Hepsi o şehrin planını ve `interCity`'yi siler.
    - Yer adı/notu/süresi değişince de plan silinir (mevcut davranış).
  - Ekleme yardımcıları:
    - mevcut `search`, `placeFromCandidate` (`poiId`/`photoUrl` taşır), `parseInput`, `placeFromParsed`,
    - yeni `Future<Place> placeFromMap(double lat, double lng)` (ters geokod; anahtarsızsa adres boş, ad koordinat metni).
    - Varsayılan yer adı `'Yeni yer'` yerine boş bırakılır; arayüz `displayName` boşsa çevrilmiş "Yeni yer" gösterir.
  - Plan:
    - `Future<void> planTrip(String tripId)`:
      - Yerleri olan her şehir için `planCity`, ardından ardışık şehir çiftleri için `InterCityPlanner.compute` çalışır.
      - İlerleme `PlanProgress`'e yazılır.
      - Sonuç sadece başlangıçtaki şehir id listesi ve şehirlerin yer/otel kimlikleri hâlâ aynıysa yazılır. Değilse sonuç atılır, `lastError` yazılmaz.
      - Hata eşlemesi: `isInvalidKey` → `invalidKey`, `isQuotaExceeded` → `quotaExceeded`, diğer `AmapException` → `other`, ağ hataları → `network`, hiç yer yok → `noPlaces`.
  - Dış uygulamalar:
    - mevcut `openNavigation(Place from, Place to, TravelMode mode)`,
    - `openInterCity(InterCityInfo info, Trip trip)` (uç noktalarla transit navigasyonu),
    - `openUrl(String url)` (dış tarayıcı).

- [ ] **Adım 1: Başarısız testleri yaz** (`SharedPreferences.setMockInitialValues({})`, anahtarsız):

```dart
test('ilk açılış: boş, varsayılan ru ve dark', () async {
  final c = AppController(); await c.load();
  expect((c.trips, c.localeCode, c.mapStyle, c.hasMapKeys), (isEmpty, 'ru', MapStyle.dark, false));
});
test('searchCity Rusça ad ile anahtarsız sonuç döner', () async {
  expect((await c.searchCity('пекин')).first.name, '北京');
});
test('anahtarsız çok şehirli plan: yersiz şehir atlanır; uç noktasız şehrin çiftleri atlanır', () async {
  // trip: Пекин (otel + 2 yer), Сиань (0 yer, merkez yok), Шанхай (2 yer)
  await c.planTrip(t.id);
  final tr = c.tripById(t.id)!;
  expect(tr.cities[0].plan, isNotNull); expect(tr.cities[1].plan, isNull); expect(tr.cities[2].plan, isNotNull);
  expect(tr.interCity, isEmpty); // Pekin→Şian ve Şian→Şanghay: Şian'ın uç noktası yok
});
test('Şian merkez koordinatlıysa iki şehirlerarası çift hesaplanır', () async {
  // aynı trip, Сиань centerLat/centerLng = 34.34, 108.94
  await c.planTrip(t.id);
  expect(c.tripById(t.id)!.interCity.length, 2);
});
test('şehir eklemek/sıralamak interCity siler; yer eklemek sadece o şehrin planını siler', () async { ... });
test('plan sürerken yer eklenirse sonuç üzerine yazılmaz', () async {
  final f = c.planTrip(t.id);
  await c.addPlace(t.id, city.id, extraPlace);
  await f;
  expect(c.tripById(t.id)!.cities.first.places.map((p) => p.id), contains(extraPlace.id));
});
test('ayarlar kalıcı: dil, stil, JS anahtarları yeniden yüklemede okunur', () async { ... });
test('export → import yeni id ile aynı içerik', () async { ... });
```

- [ ] **Adım 2:** `flutter test test/app_controller_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz.
- [ ] **Adım 5: Commit** — `feat(controller): çok şehir, ayarlar, çakışma korumalı planlama`

---

### Task 6: Dil altyapısı (ru/tk)

**Files:**
- Create: `l10n.yaml`, `lib/l10n/app_ru.arb`, `lib/l10n/app_tk.arb`, `lib/ui/app.dart`, `lib/ui/labels.dart`
- Modify: `pubspec.yaml` (`flutter_localizations: sdk: flutter`, `intl: any`, `flutter: generate: true`), `lib/main.dart`
- Test: `test/ui_smoke_test.dart` (ilk iki test)

**Interfaces:**
- Consumes: `AppController.localeCode`, enum'lar (Görev 1).
- Produces:
  - `AppLocalizations` (gen_l10n, `output-class: AppLocalizations`, `arb-dir: lib/l10n`, şablon `app_ru.arb`).
  - `TravelApp` (`lib/ui/app.dart`):
    - `MaterialApp` kurar: `locale: Locale(c.localeCode)`, `supportedLocales: [ru, tk]`.
    - Delegeler: `AppLocalizations.delegate` ve üç fallback delegesi (`_FallbackMaterialDelegate`, `_FallbackCupertinoDelegate`, `_FallbackWidgetsDelegate`). Bunlar `tk` için `Locale('ru')` yükler; Flutter'ın Material çevirileri tk içermiyor.
    - Tema `buildTheme(c.mapStyle)` (Görev 8) ile kurulur. Bu görevde geçici olarak `ThemeData.dark()` kullanılabilir.
  - `labels.dart` (saf fonksiyonlar, `AppLocalizations l` alır):
    - `travelModeLabel(l, TravelMode)`, `warningLabel(l, PlanWarning)`, `phaseLabel(l, PlanPhase)`, `errorLabel(l, AppError)`, `interCityLabel(l, InterCityMode)`,
    - `transitStepLabel(l, TransitStep)`:
      - metro/otobüs: `🚇 {line}: {from} → {to} ({stops} ост.)`,
      - tren: `🚆 {line}: {from} {departTime} → {to} {arriveTime}`; saat `HHmm` ise `HH:mm` yapılır.
    - `formatDuration(l, int sec)` (ör. `4 ч 28 мин` / `4 sag 28 min`), `formatClock(int minuteOfDay)` (`09:30`), `formatDistance(int m)` (`850 m` / `12,3 km`).
  - ARB anahtarları: spec 6.4'teki tüm ekran metinleri + yukarıdaki etiketler. Türkmence metinler Latin Türkmen alfabesiyle yazılır (ä, ç, ž, ň, ö, ş, ü, ý).
  - `main.dart` artık `TravelApp`'i `lib/ui/app.dart`'tan alır. Geçici "Arayüz tasarımı bekleniyor" ekranı silinir; `home` Görev 8'a kadar boş bir `Scaffold` olur.

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
testWidgets('tk dilinde uygulama metinleri tk, Material ru yedeğiyle açılır', (t) async {
  final c = await controllerWith(localeCode: 'tk');
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  final l = AppLocalizations.of(t.element(find.byType(Scaffold).first))!;
  expect(l.localeName, 'tk');
  expect(t.takeException(), isNull);
});
test('formatDuration / transitStepLabel', () async {
  final l = await AppLocalizations.delegate.load(const Locale('ru'));
  expect(formatDuration(l, 4 * 3600 + 28 * 60), '4 ч 28 мин');
  expect(transitStepLabel(l, const TransitStep(kind: TransitKind.rail, line: 'G1', from: '北京南', to: '上海虹桥', departTime: '0700', arriveTime: '1128')),
      '🚆 G1: 北京南 07:00 → 上海虹桥 11:28');
});
```

- [ ] **Adım 2:** `flutter test test/ui_smoke_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula. `flutter gen-l10n` (ya da `flutter pub get`) çalıştır, kod üretilsin.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz. `grep -rnE "[ğıİĞ]" lib/ui lib/l10n lib/services lib/state --include=*.dart --include=*.arb` boş dönmeli (bu harfler Rusça ve Türkmencede yok, Türkçe metin kaldığını gösterir; kod yorumları hariç tutulabilir).
- [ ] **Adım 5: Commit** — `feat(l10n): Rusça ve Türkmence arayüz altyapısı`

---

### Task 7: Harita — WebView + Amap JS API 2.0 köprüsü

**Files:**
- Create: `assets/map/map.html`, `lib/ui/map/map_bridge.dart`, `lib/ui/map/amap_map_view.dart`
- Modify: `pubspec.yaml` (`webview_flutter` ekle; `flutter_map` ve `latlong2` kaldır; `assets: [assets/map/]`)
- Test: `test/map_bridge_test.dart`

**Interfaces:**
- Consumes: `Trip`, `CityStop`, `DayPlan`, `InterCityInfo`, `MapStyle`.
- Produces:
  - `map_bridge.dart` (saf Dart, test edilebilir):
    - `String initMessage({required String key, required String securityCode, required MapStyle style, required bool is3D})`
    - `String styleMessage(MapStyle style)`, `String viewModeMessage(bool is3D)`
    - `String overviewMessage(Trip trip)`: şehir işaretleri (uç noktası olan şehirler), kesikli şehirlerarası çizgiler.
    - `String cityMessage(CityStop city, {required int? selectedDay})`: otel, numaralı yerler, günlük rotalar. Her günün renk sırası sabittir; seçili gün `#22C55E` ve kalın, diğerleri `opacity 0.35`.
    - `String focusMessage(String placeId)`
    - `sealed class MapEvent`: `MapReady`, `MarkerTapped(String id)`, `LineTapped(String fromCityId, String toCityId)`, `MapLongPressed(double lat, double lng)`, `MapError(String message)`.
    - `MapEvent? parseMapEvent(String json)`: Bilinmeyen ya da bozuk mesajda `null` döner.
    - Mesaj şekli: `{"type": "...", ...}`. JS tarafı aynı adları kullanır: `init`, `style`, `viewMode`, `overview`, `city`, `focus`.
  - `map.html`:
    - `window.app.handle(msg)` mesajları alır. `init` mesajı gelince `window._AMapSecurityConfig = {securityJsCode}` ayarlanır, sonra `https://webapi.amap.com/loader.js` dinamik olarak eklenir ve `AMapLoader.load({key, version:'2.0'})` çağrılır.
    - Stil ve 3D/2D değerleri Global Constraints'teki gibi. 2D'de `rotateEnable:false`.
    - Çizgiler `AMap.Polyline`, işaretler `AMap.Marker` (HTML içerikli: numara rozeti, otel ikonu) ile çizilir.
    - Olaylar `Bridge.postMessage(JSON)` ile Flutter'a gider.
    - Yükleme hatasında `{"type":"error"}` gönderilir.
  - `AmapMapView` widget'ı:
    - `AmapMapView({required String jsKey, required String securityCode, required MapStyle style, required bool is3D, required String? payload, required ValueChanged<MapEvent> onEvent})`
    - `payload` en son overview/city mesajıdır. `MapReady` gelmeden gönderilmez, gelince tekrar gönderilir.
    - HTML `loadFlutterAsset('assets/map/map.html')` ile yüklenir.
    - `MapError` geldiğinde ya da bağlantı yokken üstte çevrilmiş "Нет подключения" bandı gösterilir.

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
test('cityMessage: seçili gün yeşil ve otel ilk nokta', () {
  final m = jsonDecode(cityMessage(plannedCity, selectedDay: 1));
  expect(m['type'], 'city');
  final routes = m['routes'] as List;
  expect(routes[1]['color'], '#22C55E');
  expect(routes[0]['opacity'], 0.35);
  expect(m['markers'][0]['kind'], 'hotel');
});
test('overviewMessage: uç noktası olmayan şehir çizilmez', () { ... });
test('parseMapEvent', () {
  expect(parseMapEvent('{"type":"markerTapped","id":"p1"}'), isA<MarkerTapped>());
  expect(parseMapEvent('{"type":"longPress","lat":39.9,"lng":116.4}'), isA<MapLongPressed>());
  expect(parseMapEvent('bozuk'), isNull);
});
test('initMessage stil ve 3D değerlerini taşır', () {
  final m = jsonDecode(initMessage(key: 'k', securityCode: 's', style: MapStyle.dark, is3D: true));
  expect((m['mapStyle'], m['viewMode'], m['pitch']), ('amap://styles/darkblue', '3D', 50));
});
```

- [ ] **Adım 2:** `flutter test test/map_bridge_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula. `flutter pub get`.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz. `grep -rn "flutter_map\|latlong2" lib pubspec.yaml` → boş.
- [ ] **Adım 5: Commit** — `feat(map): Amap JS API 2.0 WebView haritası ve köprü`

---

### Task 8: Ana ekran (harita + çipler + kartlar) ve tema

**Files:**
- Create: `lib/ui/theme.dart`, `lib/ui/home/home_screen.dart`, `lib/ui/home/stop_card.dart`
- Modify: `lib/ui/app.dart` (`home: HomeScreen()`, `theme: buildTheme(c.mapStyle)`)
- Test: `test/ui_smoke_test.dart` (ek testler)

**Interfaces:**
- Consumes: `AppController` (Görev 5), `AmapMapView` + mesajlar (Görev 7), `labels.dart` (Görev 6).
- Produces:
  - `ThemeData buildTheme(MapStyle s)`: Renkler ve köşeler Global Constraints'teki gibi. `dark` → koyu zemin/panel, `light` → beyaz panel. Ana renk `#2563EB`.
  - `HomeScreen`, spec 6.4 düzenine göre:
    - tam ekran harita,
    - üst çubuk: ☰, gezi adı, 2D/3D düğmesi, ◐ düğmesi (`setMapStyle`),
    - şehir çipleri,
    - gün çipleri (şehir seçiliyse ve plan varsa),
    - yatay `StopCard` listesi,
    - alt menü: Harita / Ekle / Ayarlar.
  - Seçim durumu (seçili şehir id, seçili gün, 2D/3D) widget state'inde tutulur.
    - Şehir seçili değilse harita `overviewMessage`, seçiliyse `cityMessage` alır.
    - Karta dokununca `focusMessage` gönderilir. `MarkerTapped` gelince ilgili karta kaydırılır.
  - `hasMapKeys == false` → harita yerine "Введите ключ карты" kartı ve Ayarlar'a giden buton.
  - Gezi yok → ortada "Создать поездку" butonu.
  - Şehir seçili, plan yok → kartlar yerine yer listesi kartları (saatsiz) ve "Рассчитать план" butonu.
  - `StopCard`:
    - foto (`Image.network`, hata/null → kategori ikonu),
    - `displayName` (boşsa çevrilmiş "Yeni yer"), Çince ad küçük yazıyla,
    - varış–ayrılış saati,
    - bir önceki noktadan seçili ulaşım süresi,
    - yeşil "Навигация" butonu (`openNavigation`).
  - Panellerin açılış noktaları (Görev 9–11 dolduracak): `onAdd`, `onStopTap`, `onLineTap`, `onPlanSettings`, `onLongPress`. Bu görevde boş `showModalBottomSheet` iskeleti yeterli.

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
testWidgets('anahtarsız: harita yerine anahtar kartı, çökme yok', (t) async { ... expect(find.text(l.mapKeyMissing), findsOneWidget); });
testWidgets('planlı şehir: gün çipleri ve durak kartları görünür', (t) async {
  // controller'a 2 günlük planlı şehir yüklenir; şehir çipine dokunulur
  expect(find.byType(StopCard), findsWidgets);
  expect(find.text(l.dayN(2)), findsOneWidget);
});
testWidgets('◐ düğmesi temayı açığa çevirir', (t) async { ... expect(c.mapStyle, MapStyle.light); });
```

  Testlerde WebView olmadığı için `hasMapKeys` false bırakılır.
- [ ] **Adım 2:** `flutter test test/ui_smoke_test.dart` → FAIL.
- [ ] **Adım 3:** Uygula. Referans görselleri (`docs/superpowers/specs/ref/`) aç ve kart biçimini (fotoğraf üstte, ad, yeşil buton, 24 px köşe) ve alt menüyü onlara göre yap.
- [ ] **Adım 4:** `flutter test` → PASS, `flutter analyze` → temiz.
- [ ] **Adım 5: Commit** — `feat(ui): harita merkezli ana ekran ve tema`

---

### Task 9: Durak detayı ve şehirler arası paneli

**Files:**
- Create: `lib/ui/panels/stop_detail_sheet.dart`, `lib/ui/panels/inter_city_sheet.dart`
- Modify: `lib/ui/home/home_screen.dart` (açılış noktalarını bağla)
- Test: `test/ui_smoke_test.dart` (ek)

**Interfaces:**
- Consumes: `AppController.updatePlace/removePlace/setHotel/openNavigation/openInterCity/openUrl`, `labels.dart`.
- Produces:
  - `showStopDetail(BuildContext, {required String tripId, required String cityId, required String placeId})`. İçerik:
    - foto, `displayName` + Çince ad, adres,
    - `customName` ve not alanları,
    - ziyaret süresi (15 dk adımlı +/−),
    - bir sonraki adım için araba/metro/yürüyüş satırları (süre, mesafe, aktarma, ücret ¥, `transitStepLabel` listesi, tahminiyse "≈" işareti),
    - "Открыть в Amap", "Сделать отелем", "Удалить" butonları.
  - `showInterCity(BuildContext, {required String tripId, required InterCityInfo info})`. Spec 6.4'teki düzen:
    - tren / uçak / araba satırları,
    - `recommended` satırında yeşil "Рекомендуем" rozeti,
    - tren `null` ise "Поезд не найден",
    - tren saatlerinin yanında "örnek sefer saatleri, bilet sitesinden kontrol edin" notu,
    - uçak satırı "≈ (tahmini)" işaretiyle,
    - dört bilet linki butonu (Global Constraints'teki URL'ler, `openUrl`),
    - "Маршрут в Amap" (`openInterCity`).

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
testWidgets('şehirlerarası panel: önerilen rozet, tren yoksa uyarı, 4 bilet linki', (t) async {
  // info: train null, flightSec dolu, driving dolu, recommended flight
  expect(find.text(l.trainNotFound), findsOneWidget);
  expect(find.text(l.recommended), findsOneWidget);
  expect(find.byKey(const ValueKey('ticket-link')), findsNWidgets(4));
});
testWidgets('durak detayı: ziyaret süresi + düğmesi 15 dk artırır ve planı siler', (t) async { ... });
```

- [ ] **Adım 2:** FAIL → **Adım 3:** uygula → **Adım 4:** `flutter test`, `flutter analyze` temiz.
- [ ] **Adım 5: Commit** — `feat(ui): durak detayı ve şehirlerarası paneli`

---

### Task 10: Yer ekleme paneli

**Files:**
- Create: `lib/ui/panels/add_place_sheet.dart`
- Modify: `lib/ui/home/home_screen.dart` (alt menü "Ekle" ve `MapLongPressed`)
- Test: `test/ui_smoke_test.dart` (ek)

**Interfaces:**
- Consumes: `AppController.search/placeFromCandidate/parseInput/placeFromParsed/placeFromMap/addPlace/setHotel`, `ParsedLocation.systemIsGuess`, `CoordSystem`.
- Produces:
  - `showAddPlace(BuildContext, {required String tripId, required String cityId, Place? preset})`.
  - Üç sekme:
    - **Поиск:** `search(keyword, city: city.cityName)`, sonuç listesi foto + ad + adres.
    - **Ссылка / координаты:** yapıştırma alanı + "Вставить" (panodan). `systemIsGuess` true ise iki seçenekli diyalog açılır: "Google / Amap (GCJ-02)" ve "GPS / фото (WGS-84)". Seçime göre `ParsedLocation` sistemi değiştirilip `placeFromParsed` çağrılır.
    - **Haritadan:** `preset` (uzun basma) ile açılır.
  - Seçilen aday için son adım: "Место" / "Отель" seçimi → `addPlace` ya da `setHotel`.
  - Şehir seçili değilken "Ekle"ye basılırsa önce şehir seçimi istenir (gezinin şehir listesi; şehir yoksa çekmece açılır).
  - Anahtar yoksa Arama sekmesi devre dışıdır ve açıklama gösterilir.

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
testWidgets('düz koordinat yapıştırınca koordinat sistemi sorulur, WGS-84 seçimi dönüştürür', (t) async {
  // '39.9087, 116.3975' yapıştır → diyalog → WGS-84 → "Место" → şehir yer listesinde 1 yer, lat 39.9087'den farklı
});
testWidgets('anahtarsız: arama sekmesi devre dışı açıklaması', (t) async { ... });
```

- [ ] **Adım 2:** FAIL → **Adım 3:** uygula → **Adım 4:** `flutter test`, `flutter analyze` temiz.
- [ ] **Adım 5: Commit** — `feat(ui): yer ekleme (arama, link, koordinat, haritadan)`

---

### Task 11: Çekmece (geziler/şehirler), plan ayarları, Ayarlar ekranı

**Files:**
- Create: `lib/ui/drawer/trips_drawer.dart`, `lib/ui/panels/plan_settings_sheet.dart`, `lib/ui/settings/settings_screen.dart`
- Modify: `lib/ui/home/home_screen.dart`
- Test: `test/ui_smoke_test.dart` (ek)

**Interfaces:**
- Consumes: Görev 5'daki gezi, şehir, ayar ve plan metotları; `progress`, `lastError`, `labels.dart`.
- Produces:
  - `TripsDrawer`:
    - gezi listesi (seç / yeni / yeniden adlandır / sil, silmeden önce onay),
    - "Экспорт" (JSON panoya, `Clipboard.setData`) ve "Импорт" (panodan),
    - seçili gezinin şehirleri: `ReorderableListView` (`reorderCities`), silme, "Добавить город" (arama alanı → `searchCity` sonuçları; ad gösterimi seçili dile göre ru/tk, yoksa zh).
  - `showPlanSettings(BuildContext, {required String tripId})`:
    - sıralama ölçütü (araba / toplu taşıma),
    - günlük saat (4–14, 0,5 adım) ve "tek gün" anahtarı,
    - gün başlangıcı (saat seçici),
    - otele dönüş anahtarı,
    - "Рассчитать план" butonu,
    - `progress` varsa `LinearProgressIndicator` + `phaseLabel` + şehir adı,
    - `lastError` ve tüm şehirlerin plan uyarıları (`warningLabel`, tekrarsız).
  - `SettingsScreen`:
    - dil (Русский / Türkmençe),
    - Web Servisi anahtarı + "Проверить" (`testAmapKey` sonucu `errorLabel` ya da "OK"),
    - JS API anahtarı + güvenlik kodu,
    - varsayılan harita stili,
    - lbs.amap.com yönergesi (kısa metin: README 5. bölümdeki adımlar; "Web服务" ve "Web端(JS API)" türleri ayrı ayrı anlatılır).

- [ ] **Adım 1: Başarısız testleri yaz:**

```dart
testWidgets('Ayarlar: dil Türkmençe seçilince arayüz tk olur', (t) async { ... expect(c.localeCode, 'tk'); });
testWidgets('çekmece: Rusça "пекин" ile şehir eklenir', (t) async { ... expect(trip.cities.single.cityName, '北京'); });
testWidgets('plan ayarları: anahtarsız hesapla → uyarı listesinde noApiKey metni', (t) async { ... });
```

- [ ] **Adım 2:** FAIL → **Adım 3:** uygula → **Adım 4:** `flutter test`, `flutter analyze` temiz.
- [ ] **Adım 5: Commit** — `feat(ui): geziler/şehirler çekmecesi, plan ayarları, ayarlar`

---

### Task 12: Belgeler, derleme ve cihazda deneme

**Files:**
- Modify: `CLAUDE.md`, `README.md`, `android/app/src/main/AndroidManifest.xml` (gerekirse `android:label`)

- [ ] **Adım 1:** `CLAUDE.md` "Değiştirilmemesi gereken kararlar" bölümünü güncelle:
  - harita = WebView + Amap JS API 2.0 (flutter_map değil),
  - arayüz dili Rusça/Türkmence,
  - model Trip → CityStop,
  - iki Amap anahtarı.
  "Durum" bölümünü güncelle.
- [ ] **Adım 2:** `README.md` güncelle:
  - durum tablosu,
  - dosya yapısı,
  - controller metotları,
  - 5. bölüme JS API anahtarı + güvenlik kodu adımları,
  - 6. bölümde açık soruların cevapları (çok şehir, gün sayısı belirsiz, bilet dahil değil).
- [ ] **Adım 3:** `android:label` = `"Китай Тур"` gibi kısa bir Rusça ad. Ad belirlenmemişse `travel_planner` kalır ve kullanıcıya sorulur.
- [ ] **Adım 4:** `flutter analyze` → temiz; `flutter test` → hepsi PASS; `flutter build apk --release` → `√ Built build\app\outputs\flutter-apk\app-release.apk`.
- [ ] **Adım 5:** Cihazda/emülatörde dene: `flutter emulators` → varsa başlat; yoksa APK yolunu kullanıcıya ver.
  - Kontrol listesi:
    - anahtarsız açılış,
    - dil değişimi,
    - gezi + 2 şehir + yer ekleme (koordinat yapıştırma),
    - plan hesaplama (tahmini),
    - şehirlerarası paneli ve bilet linkleri.
  - Gerçek anahtarlar girildiğinde: 2D/3D, koyu/açık stil, rota çizgileri.
  - Anahtar yoksa harita kısmı "kullanıcı anahtar girince denenecek" diye raporlanır.
- [ ] **Adım 6: Commit** — `docs: README/CLAUDE.md yeni mimariye göre güncellendi`
