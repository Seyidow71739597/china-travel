# China Travel (Android APK)

Çin'e iş gezisi için yol planlayıcı. 1–3 kişi kullanır; sunucu ve hesap yok.

Gidilecek 10–15 yeri (fabrika, pazar, market…) listeye eklersiniz. **Rotany hasapla**
butonuna basınca uygulama:
- telefonun konumundan başlayarak en kısa sırayı bulur,
- gerekirse günlere böler,
- her durağın nedenini yazar («Size iň ýakyn · 4,1 km · 12 min»),
- rotayı Google haritasında çizer.

**Git** butonu Google Maps uygulamasını yol tarifiyle açar.

- Arayüz dili **Türkmence** (varsayılan) ve **Rusça**; Ayarlar'dan değişir. Arayüzde
  Türkçe metin yok.
- Tasarım: `docs/superpowers/specs/2026-12-09-china-travel-google-design.md`
- Plan: `docs/superpowers/plans/2026-12-09-china-travel-google.md`
- Görsel örnek: `Design-png/image.png`

## Anahtarsız mod (şu anki kullanım, 2026-12-09)
Kullanıcı Google Cloud'a kart vermemeyi seçti (B seçeneği). Anahtar yokken:
- **Harita:** OpenStreetMap (`flutter_map`, `ui/map/osm_map_view.dart`).
  OSM WGS-84 olduğu için GCJ-02 noktalar çizimden önce çevrilir.
- **Sıralama:** Kuş uçuşu tahminle. Çizgiler kesikli çizilir.
- **Yer ekleme:** Google Maps linki ya da koordinatla. Arama kapalıdır.
- **«Google Maps-da aç»:** Günün durakları sırayla Google Maps uygulamasına gider
  (`services/nav_links.dart`, en fazla 9 ara durak, fazlası parçalara bölünür).
- **VPN bandı:** «Google Maps için VPN» der. OSM haritası VPN'siz de açılır.

`keys.json`'a anahtar girilirse kod değişmeden Google haritası, arama ve gerçek süreler gelir.

Ortak kurallar:
- Plan tek liste olarak dikey çizelgede gösterilir (Siziň ýeriňiz → 1 → 2 …, aralarda yol
  bilgisi; `ui/home/plan_timeline.dart`). Saat ve gün yok.
- Ayarlar'da yalnızca dil ve «Synag ýerlerini goş» (6 şehirden deneme yerleri,
  `services/sample_places.dart`) var. Plan ayarları sabit: araba, tek liste.
- Harita yalnızca Çin: merkez Çin sınırları içinde kalır, en fazla 4. seviyeye uzaklaşır.
- Konum Çin dışındaysa kullanılmaz (Çin içindeyse mesafe ne olursa olsun kullanılır); sıralama listenin ilk yerinden
  başlar ve `farFromStart` uyarısı çıkar.
- Konum izni 30 sn içinde gelmezse konumsuz devam edilir.

## 1. Durum (2026-12-09)
- Google haritalı tek liste sürümü yazıldı.
  - `flutter analyze` temiz, tüm testler geçiyor.
  - Release APK ve web sürümü derleniyor.
- Chrome'da anahtarsız mod denendi: OSM haritası, yer ekleme, rota, Google Maps butonu.
- Gerçek Google anahtarıyla henüz denenmedi: harita, arama, gerçek süreler, uydu kayması
  düzeltmesi.

## 2. Teknik kararlar
- **Harita:** `google_maps_flutter`. Android ve web'de aynı kod. İki görünüm var:
  Normal ve Hemra (uydu, `MapType.hybrid`).
- **Arama:** Google Places API (New) `places:searchText`, `regionCode: CN`.
- **Süreler ve çizgiler:** Google Routes API.
  - `computeRouteMatrix`: tüm çiftlerin süresi.
  - `computeRoutes`: her bacağın çizgisi.
  - Google Çin'de toplu taşıma süresi vermez; yalnızca araba ve yürüyüş var.
  - Ağ ya da kota hatasında kuş uçuşu tahmin kullanılır (`estimator.dart`) ve uyarı gösterilir.
- **Koordinatlar:** Uygulama içi her şey **GCJ-02**.
  - Google'ın Çin yol haritası ve Places GCJ-02 kullanır.
  - Uydu görüntüsü WGS-84'tür. Uydu açıkken noktalar `ui/map/map_points.dart` ile
    çevrilip çizilir.
  - GPS konumu (WGS-84) girişte GCJ-02'ye çevrilir (`services/location_service.dart`).
  - Aynı sebeple telefonun mavi konum noktası kapalıdır; yerine plan başlangıcı işareti çizilir.
- **Sıralama:** `RouteOptimizer` (Held–Karp ≤ 15 yer, üstü sezgisel; dönüşsüz) ve
  `DayPlanner` (günlük saat sınırı).
  - Düğüm 0 başlangıçtır. Konum yoksa sanal düğüm, listenin ilk yerini başa zorlar.
- **Neden kodları:** `StopReason` (`nearestToYou`, `firstInList`, `nearestNext`, `next`).
  Metinler `ui/labels.dart` içinde.
- **Durum yönetimi:** `provider` ve tek `AppController`. Ekranlar servislere doğrudan
  dokunmaz.
- **Veri:** `shared_preferences` JSON.
  - Anahtarlar: `places_v3`, `plan_v3`, `settings_v3`, `locale`, `map_layer`, `leg_cache_v3`.
- **Bağlantı kontrolü:** Android'de `https://www.google.com/generate_204` (5 sn). Google'a
  ulaşılamazsa haritanın üstünde VPN uyarısı çıkar.
- **Android:** Google Play Hizmetleri gerekir (Huawei vb. desteklenmez).

## 3. Dosya yapısı
```
lib/
  main.dart                     web'de Maps JS betiğini yükler, controller'ı başlatır
  platform/web_maps_loader*.dart
  models/  place, category, leg, plan (PlanSettings, RoutePlan, DayPlan, PlannedStop,
           StopReason), plan_codes, travel_mode, map_layer
  services/ google_client, route_planner, route_optimizer, day_planner, estimator,
            leg_cache, location_service, location_parser, link_resolver, geo, polyline,
            storage
  state/app_controller.dart
  ui/ app, theme, labels
      map/ google_map_view, map_points
      home/ home_screen, stop_row
      panels/ add_place_sheet, place_detail_sheet
      settings/ settings_screen
  l10n/ app_ru.arb (şablon), app_tk.arb
```
ARB'ler doğrudan düzenlenir, ardından `flutter gen-l10n` çalıştırılır.

## 4. Kurulum ve komutlar
```
flutter pub get
flutter test
flutter analyze
flutter run -d chrome --dart-define-from-file=keys.json        # Chrome'da önizleme
flutter build apk --release --dart-define-from-file=keys.json
```
`keys.json` yoksa `keys.example.json`'u kopyalayın. Anahtar boşsa uygulama yine açılır:
- haritanın yerinde bilgi kartı görünür,
- arama kapalıdır,
- süreler tahminidir.

## 5. Google anahtarı
Tek anahtar dört API için kullanılır.

1. https://console.cloud.google.com → yeni proje açın.
2. **Faturalandırma** hesabı ekleyin. Kart istenir, ama aşağıdaki kotalar ücretsizdir:
   - Android haritası sınırsız,
   - diğer API'lerde aylık ücretsiz kullanım bu uygulama için fazlasıyla yeter.
3. **API'ler ve Hizmetler → Kitaplık** bölümünden şunları etkinleştirin:
   - Maps SDK for Android
   - Maps JavaScript API (Chrome önizlemesi için)
   - Places API (New)
   - Routes API
4. **Kimlik bilgileri → API anahtarı oluştur.**
5. Proje kökünde `keys.json` oluşturun: `{"MAPS_API_KEY": "anahtar"}`. Bu dosya git'e girmez.
   - Gradle bu dosyayı okuyup anahtarı manifest'e koyar.
   - Dart tarafı anahtarı `--dart-define-from-file` ile alır.
6. İsteğe bağlı: anahtarı kısıtlayın. Örnek: Android paket adı
   `com.travelplanner.travel_planner` + SHA-1, web için `http://localhost:*`.

## Yeni sürüm yayınlama (uygulama içi güncelleme)
Uygulama Ayarlar'daki «Täzelenmäni barla» ile açık depo
`Seyidow71739597/china-travel-releases`'teki son sürümü okur (token yok). Kod o depoda değil.

1. `pubspec.yaml` içinde `version`'ı artır (ör. `1.0.1+2`; `+` sonrası her sürümde büyümeli).
2. `flutter build apk --release --dart-define-from-file=keys.json`
3. Yayınla (etiket `v` + sürüm, dosya adı `.apk` ile bitmeli):
   ```
   gh release create v1.0.1 build/app/outputs/flutter-apk/app-release.apk -R Seyidow71739597/china-travel-releases -t "1.0.1" -F notlar.md
   ```
   `gh` burada: `C:\Users\User\tools\gh\bin\gh.exe`. GitHub'a VPN proxy'si üzerinden çıkılıyor:
   önce `$env:HTTPS_PROXY="http://127.0.0.1:10809"`.
   `notlar.md` biçimi: `## tk` altında Türkmence, `## ru` altında Rusça maddeler.

**İmza anahtarı:** `android/app/upload-keystore.jks` + `android/key.properties` (ikisi de git dışında).
Kaybolursa telefonlar yeni sürümü güncelleme olarak kabul etmez (silip yeniden kurmak gerekir):
ikisini de güvenli bir yere yedekle.

## 6. Sıradaki işler
- Gerçek anahtarla cihazda deneme: harita, arama, rota çizgileri, uydu kayması, VPN uyarısı.
- Uygulama ikonu hâlâ Flutter'ın varsayılanı.
