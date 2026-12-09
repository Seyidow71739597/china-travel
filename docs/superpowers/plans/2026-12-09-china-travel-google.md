# China Travel (Google) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Uygulamayı tek listeli, Google haritalı «China Travel»a çevirmek: yerleri ekle → konumdan başlayan en kısa sıra + neden + günler + Google'da çizili rota.

**Architecture:** `google_maps_flutter` (Android + web) harita; Google Places (New) ve Routes REST çağrıları `GoogleClient` içinde; mevcut `RouteOptimizer`/`DayPlanner`/`estimator`/`location_parser`/`geo` korunur. Tek `AppController` (provider). Amap, WebView, şehir/gezi/otel modeli silinir.

**Tech Stack:** Flutter 3.47 / Dart 3.13 (pubspec sdk `>=3.4.0`: aynı kapsamda birden çok `_` yok), provider, http, shared_preferences, google_maps_flutter, geolocator, url_launcher, uuid, gen_l10n.

**Spec:** `docs/superpowers/specs/2026-12-09-china-travel-google-design.md`

## Global Constraints
- Uygulama adı: `China Travel` (ARB `appTitle`, `android:label`, web `<title>`).
- Diller: `tk` (varsayılan, şablon değil ama ilk açılışta seçili) ve `ru`. Arayüzde Türkçe metin yok. Metinler yalnızca `lib/l10n/app_tk.arb` / `app_ru.arb`; ARB'ler doğrudan düzenlenir, ardından `flutter gen-l10n`.
- Bağlantı yok metni: tk `Baglanyşyk ýok. Karta birikmek üçin VPN arkaly birikiň`, ru `Нет подключения. Для карты подключитесь через VPN`.
- Kategoriler (sıra sabit): `factory` (tk Fabrik / ru Фабрика), `bazaar` (Bazar / Рынок), `market` (Market / Магазин), `restaurant` (Restoran / Ресторан), `office` (Ofis / Офис), `other` (Başga / Другое).
- Uygulama içi koordinatlar GCJ-02; yalnızca uydu görünümünde çizim için WGS-84'e çevrilir; GPS (WGS-84) girişte GCJ-02'ye çevrilir.
- Ekranlar yalnızca `AppController` ile konuşur. Servisler kod döndürür (`PlanWarning`, `AppError`, `StopReason`); çeviri `lib/ui/labels.dart`.
- Google anahtarı yalnızca git'e girmeyen `keys.json` (`{"MAPS_API_KEY":"..."}`) üzerinden; koda/ARB'ye gömülmez. Dart'ta `const String.fromEnvironment('MAPS_API_KEY')`.
- Görünüm `Design-png/image.png`: zemin `#FFFFFF`, kenar `#E5E7EB`, metin `#111827`, gri `#6B7280`, ana buton lacivert `#0B1533`, metin butonu mavi `#2563EB`, kart köşesi 16, buton köşesi 12, satır ikonları 44 px yuvarlak `#F3F4F6` zeminli.
- 1–3 kullanıcı, sunucu yok. Eski kayıtlı veri taşınmaz.

## Review Focus
1. Uydu ↔ Normal geçişinde işaretlerin kayması (WGS/GCJ çevirisi iki yönde de doğru mu, basılı tutulan nokta GCJ-02'ye dönüyor mu).
2. Konum izni reddedildiğinde/zaman aşımında plan yine çıkmalı (ilk yerden başla), çökme yok.
3. Google 403/429/ağ hatası: plan tahminle çıkmalı ve uyarı görünmeli; matris kısmen başarısızsa o çiftler tahmin.
4. Plan hesaplanırken liste değişirse (yer eklendi/silindi/süre değişti) sonuç atılmalı.
5. Anahtar yokken (keys.json yok) uygulama açılmalı, harita yerine açıklama kartı.

---

### Task 0: Dal ve hazırlık

- [ ] **Step 1:** `git checkout -b feature/china-travel-google` (mevcut `feature/harita-cok-sehir` üstünden). `Design-png/` commit edilir.
- [ ] **Step 2:** `.gitignore`'a `keys.json` ekle; `keys.example.json` (`{"MAPS_API_KEY": ""}`) commit et.
- [ ] **Step 3:** `flutter create --platforms web .` ile web platformunu ekle (yalnızca `web/` oluşur; `lib/` ve `test/`e dokunulmadığını `git status` ile doğrula).
- [ ] **Step 4:** Commit: `chore: China Travel dalı, web platformu, keys.json`.

### Task 1: Modeller

**Files:**
- Create: `lib/models/category.dart`, `lib/models/plan.dart`
- Rewrite: `lib/models/place.dart`, `lib/models/leg.dart`, `lib/models/travel_mode.dart`, `lib/models/plan_codes.dart`
- Delete: `lib/models/trip.dart`, `city_stop.dart`, `inter_city.dart`, `transit_step.dart`, `map_style.dart`
- Test: `test/models_test.dart` (yeniden yaz)

**Interfaces (Produces):**
- `enum PlaceCategory { factory, bazaar, market, restaurant, office, other }`
- `enum TravelMode { driving, walking }`
- `class Place { id, name, address, lat, lng, category, visitMinutes (varsayılan 60), note; copyWith; toJson/fromJson }`
- `typedef LatLng = (double lat, double lng);` `class Leg { durationSec, distanceM, polyline: List<LatLng>, estimated }`
- `enum StopReason { nearestToYou, firstInList, nearestNext, next }`
- `class PlannedStop { placeId, reason, legFromPrev: Leg, arriveMinute, leaveMinute }`
- `class DayPlan { dayIndex, stops: List<PlannedStop> }`
- `class PlanSettings { mode (driving), dailyHours (double? null=tek gün), dayStartMinute (540) }`
- `class RoutePlan { start: LatLng?, days, warnings: List<PlanWarning>, createdAt, settings }`
- `enum PlanWarning { noApiKey, quotaExceeded, connectionError, apiError, noLocation }`; `enum AppError { invalidKey, quotaExceeded, network, noPlaces, other }`; `enumListFromJson` korunur. `PlanPhase` silinir.

- [ ] **Step 1: Failing test** — `models_test.dart`: Place, PlanSettings, RoutePlan JSON gidiş-dönüşü eşit; bilinmeyen kategori adı `other`'a düşer; `Leg.polyline` JSON `[[lat,lng]]`.
- [ ] **Step 2:** `flutter test test/models_test.dart` → FAIL (derleme).
- [ ] **Step 3:** Modelleri yaz; silinen modellere bağlı dosyalar derlenmeyecek — bu görevde yalnızca `test/models_test.dart` çalıştırılır.
- [ ] **Step 4:** `flutter test test/models_test.dart` → PASS.
- [ ] **Step 5:** Commit `feat: tek liste modelleri (kategori, plan, neden)`.

### Task 2: GoogleClient

**Files:**
- Create: `lib/services/google_client.dart`, `lib/services/polyline.dart` (yeniden yaz: Google encoded polyline)
- Delete: `lib/services/amap_client.dart`, `test/amap_client_test.dart`
- Test: `test/google_client_test.dart`, `test/polyline_test.dart` (yeniden yaz)

**Interfaces (Produces):**
- `class GoogleException implements Exception { int status; bool get isQuota (429 veya RESOURCE_EXHAUSTED); bool get isKey (403/PERMISSION_DENIED/API_KEY_INVALID) }`
- `class PlaceCandidate { name, address, lat, lng }`
- `GoogleClient({required String key, http.Client? http})`
  - `Future<List<PlaceCandidate>> searchText(String q)` → POST `https://places.googleapis.com/v1/places:searchText`, başlıklar `X-Goog-Api-Key`, `X-Goog-FieldMask: places.displayName,places.formattedAddress,places.location`, gövde `{"textQuery": q, "regionCode": "CN"}` (dil: `languageCode` uygulama dili).
  - `Future<List<List<(int sec, int m)?>>> routeMatrix(List<LatLng> pts, TravelMode m)` → POST `https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix`, FieldMask `originIndex,destinationIndex,duration,distanceMeters,condition`; `ROUTE_EXISTS` olmayan eleman `null`. En fazla 25 nokta.
  - `Future<Leg> route(LatLng a, LatLng b, TravelMode m)` → POST `https://routes.googleapis.com/directions/v2:computeRoutes`, FieldMask `routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline`; polyline `simplifyPolyline(max:200)`.
  - `Future<bool> reachable()` → GET `https://www.google.com/generate_204`, 5 sn, 204 → true.
- `List<LatLng> decodeGooglePolyline(String)`, `List<LatLng> simplifyPolyline(List<LatLng>, {int max = 200})`.
- Süreler `"123s"` biçiminde gelir → int.

- [ ] **Step 1: Failing tests** (http `MockClient`): searchText istek başlıkları/gövdesi ve ayrıştırma; matris elemanı `condition: ROUTE_NOT_FOUND` → null; route polyline çözülüyor; 429 → `isQuota`, 403 → `isKey`; `decodeGooglePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@')` → `[(38.5,-120.2),(40.7,-120.95),(43.252,-126.453)]`.
- [ ] **Step 2:** FAIL. **Step 3:** Uygula. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat: Google Places/Routes istemcisi`.

### Task 3: RoutePlanner

**Files:**
- Create: `lib/services/route_planner.dart`
- Modify: `lib/services/estimator.dart` (`Leg estimate(LatLng a, LatLng b, TravelMode m)`), `lib/services/leg_cache.dart` (anahtar `leg_cache_v3`, `LatLng` tabanlı)
- Delete: `trip_planner.dart`, `matrix_builder.dart`, `inter_city_planner.dart`, `china_cities.dart` ve testleri (`trip_planner_test`, `inter_city_test`)
- Keep: `route_optimizer.dart`, `day_planner.dart` (+ testleri)
- Test: `test/route_planner_test.dart`

**Interfaces:**
- Consumes: `GoogleClient` (Task 2), modeller (Task 1).
- Produces: `RoutePlanner({GoogleClient? client, required LegCache cache})`; `Future<RoutePlan> plan(List<Place> places, LatLng? start, PlanSettings s)`; `ArgumentError` boş listede.

Algoritma: düğümler = [start?] + yerler. Matris Google'dan (client null → tahmin + `noApiKey`; hata → tahmin + `warningFor(e)`; null eleman → o çift tahmin). `RouteOptimizer.solve(cost, returnToStart:false)`; start yoksa yerlerin ilk elemanı başlangıç düğümü ve ziyaret edilen ilk durak olur (`firstInList`) ve uyarıya `noLocation` eklenir. Günler `DayPlanner.split` (dönüşsüz). Bacak çizgileri `client.route` (hata → tahmin, `estimated:true`). Nedenler: ilk durak start varsa `nearestToYou` (yalnızca matriste start'a en yakın yerse; değilse `next`), diğerleri öncekinden kalanlara en kısa süreli ise `nearestNext`, yoksa `next`. Saatler `dayStartMinute` + süre + `visitMinutes`.

- [ ] **Step 1: Failing tests** (sahte `GoogleClient` alt sınıfı, sabit matris): (a) 3 yer + start → start'a en yakın ilk, sıra matrise göre, ilk neden `nearestToYou`; (b) start null → ilk durak listenin ilki, `firstInList`, uyarı `noLocation`; (c) client null → tüm bacaklar `estimated`, uyarı `noApiKey`; (d) matris `GoogleException(429)` → `quotaExceeded`, plan yine dolu; (e) `dailyHours: 2` ile 4×60 dk yer → >1 gün; (f) boş liste → `ArgumentError`.
- [ ] **Step 2:** FAIL. **Step 3:** Uygula. **Step 4:** `flutter test test/route_planner_test.dart test/route_optimizer_test.dart` PASS.
- [ ] **Step 5:** Commit `feat: konumdan başlayan rota planlayıcı ve neden kodları`.

### Task 4: Storage + AppController + eski arayüzün temizlenmesi

**Files:**
- Rewrite: `lib/services/storage.dart` (anahtarlar `places_v3`, `plan_v3`, `settings_v3`, `locale`, `map_type`), `lib/state/app_controller.dart`
- Create: `lib/services/location_service.dart`
- Delete: `lib/ui/map/` (bridge, amap view), `assets/map/`, `lib/ui/drawer/`, `lib/ui/panels/inter_city_sheet.dart`, `test/map_bridge_test.dart`, eski panel/ui testleri (`panels_test`, `ui_smoke_test`, `settings_test` — Task 7–8'de yeniden yazılır)
- Temporary: `lib/ui/home/home_screen.dart` → derlensin diye boş `Scaffold` (Task 7'de yazılır); derlenmeyen diğer ui dosyaları (`stop_card`, `add_place_sheet`, `stop_detail_sheet`, `plan_settings_sheet`, `settings_screen`) silinir.
- Test: `test/app_controller_test.dart` (yeniden yaz), `test/location_test.dart` (parser testleri kalır)

**Interfaces (Produces):**
- `abstract class LocationService { Future<LatLng?> current(); }` (`GeoLocationService`: geolocator, izin iste, 10 sn zaman aşımı, WGS→GCJ; hata/ret → null).
- `enum MapType { normal, satellite }` (`lib/models/map_type.dart`).
- `AppController({GoogleClient? client, LocationService? location, String apiKey = const String.fromEnvironment('MAPS_API_KEY')})`
  - Alanlar: `places`, `plan` (RoutePlan?), `settings`, `localeCode` (varsayılan `'tk'`), `mapType`, `planning` (bool), `online` (bool?, null=bilinmiyor), `hasApiKey`, `lastError`.
  - `load()`, `setLocale`, `setMapType`, `updateSettings(PlanSettings)` (planı siler), `checkOnline()` (web'de `true`).
  - `addPlace(Place)`, `updatePlace(Place)`, `removePlace(id)`, `reorderPlaces(old, new)` — her biri planı siler.
  - `search(q) → List<PlaceCandidate>`, `placeFromCandidate(c, category)`, `parseInput(text)` / `placeFromParsed(...)` (mevcut parser), `placeFromMap(LatLng gcj)`.
  - `planRoute()` — konum al, `RoutePlanner.plan`; bitince imza (yer id + koordinat + visitMinutes + settings) değiştiyse sonucu at.
  - `openNavigation(Place)` → `https://www.google.com/maps/dir/?api=1&destination=lat,lng&travelmode=driving|walking`.
  - `placeById(id)`.

- [ ] **Step 1: Failing tests** (`SharedPreferences.setMockInitialValues`, sahte LocationService/GoogleClient): ilk açılış `localeCode=='tk'`; ekle/sil kalıcı (yeni controller `load` sonrası aynı); yer eklemek planı siler; `planRoute` sahte konumla `plan.start` dolu; konum null → plan var + `noLocation`; plan sırasında yer eklenirse sonuç atılır (planlayıcıyı Completer ile beklet); `openNavigation` URL'i (url_launcher test kancası ya da üretilen URL fonksiyonu `navigationUrl(Place, TravelMode)` test edilir).
- [ ] **Step 2:** FAIL. **Step 3:** Uygula + silmeler. **Step 4:** `flutter analyze` temiz, `flutter test` PASS.
- [ ] **Step 5:** Commit `feat: tek listeli AppController; Amap/WebView/şehir arayüzü kaldırıldı`.

### Task 5: Platform: bağımlılıklar, anahtar, ad, web

**Files:** `pubspec.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/network_security_config.xml` (sil, manifest referansını kaldır), `lib/main.dart`, `lib/web_maps_loader*.dart`, `web/index.html`, `web/manifest.json`

- [ ] **Step 1:** pubspec: `webview_flutter` çıkar; `google_maps_flutter`, `geolocator` ekle; `assets/map/` girdisini kaldır. `flutter pub get`.
- [ ] **Step 2:** Gradle: proje kökündeki `keys.json` varsa `groovy.json.JsonSlurper` ile oku, `manifestPlaceholders["mapsApiKey"] = ...` (yoksa `""`). Manifest: `<meta-data android:name="com.google.android.geo.API_KEY" android:value="${mapsApiKey}"/>`, `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION`, `android:label="China Travel"`, Amap `queries` girdilerini (`com.autonavi.minimap`, `amapuri`) kaldır.
- [ ] **Step 3:** Web: `main()` `kIsWeb` ve anahtar doluysa `https://maps.googleapis.com/maps/api/js?key=KEY` betiğini `package:web` ile ekleyip `onload`'ı bekler (koşullu import: `web_maps_loader_stub.dart` / `web_maps_loader_web.dart`). `web/index.html` ve `manifest.json` adı `China Travel`.
- [ ] **Step 4:** Doğrula: `flutter analyze` temiz; `flutter build apk --release --dart-define-from-file=keys.json` (keys.json yoksa boş örnekle) başarılı; `flutter build web --dart-define-from-file=keys.json` başarılı.
- [ ] **Step 5:** Commit `chore: google_maps_flutter, geolocator, anahtar akışı, China Travel adı`.

### Task 6: Tema ve metinler

**Files:** `lib/ui/theme.dart` (yeniden), `lib/ui/app.dart`, `lib/l10n/app_tk.arb`, `lib/l10n/app_ru.arb`, `l10n.yaml`, `lib/ui/labels.dart`
- Global Constraints renkleri; tek açık tema (`MapStyle` yok). `l10n.yaml` şablonu `app_ru.arb` kalabilir; uygulama `localeCode` ile `tk` başlar. tk→ru Material yedek delegeleri korunur.
- ARB: eski şehir/otel/bilet/Amap anahtarlarını sil; ekle: `appTitle`, `noConnection`, `noKeyTitle`, `noKeyBody`, `mapNormal` (Normal/Обычная), `mapSatellite` (Hemra/Спутник), `addPlace` (Ýer goş/Добавить место), `planRoute` (Rotany hasapla/Рассчитать маршрут), `go` (Git/Ехать), `cancel` (Ýatyr/Отмена), `save` (Ýatda sakla/Сохранить), kategori adları, neden metinleri (`reasonNearestToYou` «Size iň ýakyn» / «Ближе всего к вам», `reasonFirstInList`, `reasonNearestNext` «{prev} ýerinden iň ýakyn», `reasonNext` «{prev} ýerinden»), uyarılar (`warnNoLocation` vb.), ayarlar metinleri, gün etiketi (`dayN`).
- `labels.dart`: `categoryLabel`, `categoryIcon` (factory `Icons.factory_outlined`, bazaar `Icons.storefront_outlined`, market `Icons.shopping_bag_outlined`, restaurant `Icons.restaurant_outlined`, office `Icons.business_outlined`, other `Icons.place_outlined`), `reasonLabel(l, stop, prevName)` (+ « · 4,1 km · 12 min»), `warningLabel`, `errorLabel`, `formatDuration`, `formatDistance`, `formatClock`.

- [ ] **Step 1: Failing test** `test/labels_test.dart`: tk/ru `reasonLabel` metinleri, `formatDistance(l, 4100)` → `4,1 km` (tk) / `4,1 км` (ru), tüm kategorilerin etiket ve ikonu var.
- [ ] **Step 2–4:** FAIL → uygula (`flutter gen-l10n`) → PASS.
- [ ] **Step 5:** Commit `feat: açık tema ve tk/ru metinleri`.

### Task 7: Harita ve ana ekran

**Files:** Create `lib/ui/map/google_map_view.dart`, `lib/ui/map/map_points.dart`; Rewrite `lib/ui/home/home_screen.dart`, `lib/ui/home/stop_row.dart`; Test `test/map_points_test.dart`, `test/home_test.dart`

**Interfaces:**
- `LatLng displayPoint(LatLng gcj, MapType t)` (uydu → WGS-84), `LatLng storedPoint(LatLng shown, MapType t)` (ters).
- `GoogleMapView({places, plan, selectedDay, mapType, focusId, onLongPress(LatLng gcj), onMarkerTap(id)})` — `GoogleMap` `mapType: normal|hybrid`, işaretler (sıra numarası + kategori, `BitmapDescriptor` ile basit numaralı daire), polyline `#2563EB` 5 px, `CameraUpdate.newLatLngBounds` ile sığdır, `myLocationEnabled`.
- Ana ekran: anahtar yok → `noKey` kartı; `online == false` → harita üstünde `noConnection` bandı (+ «Täzeden synanyş» `checkOnline`); üstte `appTitle`, Normal/Uydu `SegmentedButton`, ayarlar ikonu; altta `DraggableScrollableSheet` (beyaz, üst köşeler 24): gün çipleri (>1 gün), plan varsa sıralı `StopRow` (ikon dairesi + numara, ad, gri `reasonLabel`, saat, mavi `go` metin butonu), plan yoksa ekleme sırasındaki yerler; lacivert tam genişlik `planRoute` (planlanırken ilerleme), `+ addPlace` metin butonu; uyarılar sarı satır.

- [ ] **Step 1: Failing tests:** `map_points_test`: Pekin GCJ noktası uydu için WGS'e gider, `storedPoint(displayPoint(p))` ≈ p (1e-5); normal görünümde değişmez. `home_test` (harita yerine anahtarsız controller → `noKey` kartı; `GoogleMap` testte kurulmaz): 3 yer + plan ile sıralı satırlar ve tk neden metni görünür; `online=false` → `noConnection` metni; `planRoute` butonu `controller.planRoute`'u çağırır.
- [ ] **Step 2–4:** FAIL → uygula → PASS.
- [ ] **Step 5:** Chrome kontrolü: `flutter run -d chrome --dart-define-from-file=keys.json` (anahtar yoksa `noKey` kartı ve liste görünmeli). Commit `feat: Google harita ve ana ekran`.

### Task 8: Yer ekleme, yer detayı, ayarlar

**Files:** Create `lib/ui/panels/add_place_sheet.dart`, `lib/ui/panels/place_detail_sheet.dart`, `lib/ui/settings/settings_screen.dart`; Test `test/panels_test.dart`, `test/settings_test.dart`
- Ekleme paneli (görselin 1. ekranı): üst satır `cancel` · `addPlace` · `save`; arama kutusu (büyüteç, köşe 12) → `search` sonuçları liste; `link-field` (link/koordinat, mevcut GCJ/WGS diyaloğu korunur); ad alanı; kategori satırları (ikon dairesi, ad), seçili satır gri zemin; `save` seçili sonucu/linki kategoriyle ekler. Haritada basılı tutma da bu paneli koordinatla açar.
- Detay paneli (görselin 3. ekranı gibi kart): ad, adres, kategori seçici, ziyaret süresi `visit-minus`/`visit-plus` (15 dk adım, 15–480), not, `delete`.
- Ayarlar: dil `SegmentedButton` (Türkmençe/Русский), yol türü (Maşyn/Pyýada), günlük saat (Çäksiz/4/6/8/10), gün başlangıcı (saat seçici).

- [ ] **Step 1: Failing tests:** link `30.27,120.15` + kategori Fabrik + `save` → `places` 1, kategori `factory`; detayda `visit-plus` → 75 dk; ayarlarda Русский → `localeCode=='ru'`; yol türü Pyýada → `settings.mode==walking` ve plan silinir.
- [ ] **Step 2–4:** FAIL → uygula → PASS.
- [ ] **Step 5:** Commit `feat: yer ekleme/detay panelleri ve ayarlar`.

### Task 9: Belgeler ve son doğrulama

- [ ] **Step 1:** `README.md` ve `CLAUDE.md`'yi yeni mimariye göre yaz: Google (Amap yok), keys.json akışı, Google Cloud kurulum adımları (proje → faturalandırma → 4 API'yi aç: Maps SDK for Android, Maps JavaScript API, Places API (New), Routes API → anahtar, Android paket adı + SHA-1 ve web referrer kısıtı), tk varsayılan, tek liste, Chrome komutu. Eski "değiştirilmemesi gereken kararlar" listesi güncellenir.
- [ ] **Step 2:** `flutter analyze` temiz; `flutter test` hepsi PASS; `flutter build apk --release --dart-define-from-file=keys.json` başarılı.
- [ ] **Step 3:** Chrome'da ve emülatörde aç: tk açılış, yer ekleme (koordinatla), kategori ikonu, plan (anahtarsızsa tahmin + uyarı), Ayarlar'dan ru.
- [ ] **Step 4:** Commit `docs: China Travel mimarisi`.
