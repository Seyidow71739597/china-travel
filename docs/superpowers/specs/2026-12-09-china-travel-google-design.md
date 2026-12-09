# China Travel — Google haritalı tek liste tasarımı (2026-12-09)

Bu belge `2026-12-08-harita-arayuz-cok-sehir-design.md` belgesinin yerini alır.
Görsel referans: `Design-png/image.png`.

## Amaç
Çin'e iş gezisine giden 1–3 kişi, gidecekleri 10–15 yeri (fabrika, pazar, market…)
listeye ekler. Uygulama, telefonun o anki konumundan başlayarak en kısa sırayı bulur,
günlere böler, her durak için nedenini söyler («size iň ýakyn: 4,1 km, 12 min») ve
rotayı Google haritasında çizer.

## Hedefler
- Tek liste: «China». Gezi listesi, şehirler, otel, şehirler arası ulaşım, dışa/içe
  aktarma, çekmece **yok**.
- Uygulama adı **China Travel**. Varsayılan dil **Türkmence** (Latin), Ayarlar'dan
  **Rusça**. Arayüzde Türkçe metin yok.
- Harita: normal **Google haritası**, iki görünüm: **Normal** ve **Uydu**. 3D/koyu stil yok.
- Google'a ulaşılamıyorsa haritanın üstünde: «Baglanyşyk ýok. Karta birikmek üçin VPN
  arkaly birikiň» (ru: «Нет подключения. Для карты подключитесь через VPN»).
- Görünüm `Design-png/image.png` gibi: beyaz zemin, ince kenarlı yuvarlak beyaz kartlar,
  lacivert ana buton, mavi metin butonları, solda yuvarlak ikonlu satırlar.
- Her değişiklik Chrome'da (`flutter run -d chrome`) da gösterilebilsin.

## Hedef dışı
- Amap (tamamen kalkar), WebView haritası, toplu taşıma süreleri (Google Çin'de vermiyor),
  bilet, sunucu, hesap sistemi, yer fotoğrafları.

## Yaklaşımlar
1. **`google_maps_flutter` + Google REST (Places, Routes)** — seçildi. Android ve web'de
   aynı kod; Chrome önizlemesi çalışır; Android haritası ücretsiz.
2. WebView içinde Google Maps JS — Google Play gerektirmez ama Chrome'da WebView yok.
3. Harita Google, süreler Amap — Amap hesabı Çin telefonu isteyebilir; kullanıcı Amap
   istemedi.

## Kullanıcının verdiği kararlar
- Sıralama **telefonun konumundan** başlar; konum yoksa listedeki ilk yerden.
- Yerlerin **kategorisi** olur: Fabrika, Bazar, Market, Restoran, Ofis, Başga. İkonlar
  ekleme listesinde ve harita işaretlerinde görünür.
- Varsayılan ve tek harita Google.
- Google Cloud hesabı birlikte açılacak (ücretsiz kotalar yeterli).

## Nasıl çalışır
1. **Yer ekleme** (görseldeki «Activity Type» ekranı gibi bir panel):
   - Google Places metin araması,
   - Google Maps linki / koordinat yapıştırma (mevcut `location_parser`, `link_resolver`),
   - haritada basılı tutma.
   - Kategori seçilir, ad düzenlenebilir.
2. **Rotany hasapla**:
   - Başlangıç = GPS konumu (WGS-84 → GCJ-02).
   - Google Routes `computeRouteMatrix` ile tüm çiftlerin araba (ya da yürüyüş) süresi.
   - Mevcut `RouteOptimizer` (dönüşsüz) ile sıra, `DayPlanner` ile günler.
   - Her bacak için `computeRoutes` ile yol çizgisi.
   - Ağ/kota hatasında düz çizgi tahmini (`estimator`) ve uyarı.
3. **Neden** bilgisi kod olarak döner (`StopReason`): ilk durak «konumunuza en yakın»,
   diğerleri «öncekinden X km, Y dk» + önceki duraktan en yakın kalan yer ise «en yakın».
   Çeviri `labels.dart` içinde.
4. **Git** butonu Google Maps'i yol tarifiyle açar
   (`https://www.google.com/maps/dir/?api=1&destination=lat,lng&travelmode=driving`).

## Koordinatlar
- Uygulama içi her şey **GCJ-02** (Google'ın Çin yol haritası GCJ-02, Places de öyle döner).
- **Uydu** görünümü WGS-84: uydu açıkken işaretler ve çizgiler `geo.dart` ile WGS-84'e
  çevrilip çizilir; basılı tutulan nokta geri GCJ-02'ye çevrilir.

## Google anahtarı
- Tek anahtar (Maps SDK for Android, Maps JavaScript API, Places API (New), Routes API).
- Proje kökünde git'e girmeyen `keys.json`: `{"MAPS_API_KEY": "..."}`.
  - Dart: `--dart-define-from-file=keys.json`, `String.fromEnvironment('MAPS_API_KEY')`.
  - Android: Gradle `keys.json`'u okuyup manifest'e `com.google.android.geo.API_KEY` koyar.
  - Web: `main()` içinde Maps JS betiği anahtarla dinamik yüklenir.
- Ayarlar ekranında anahtar alanı yok. Anahtar yoksa uygulama açılır, harita yerine
  açıklama kartı, rotalar tahmin.

## Ekranlar
- **Ana ekran**: tam ekran harita; üstte «China Travel» ve Normal/Uydu seçici, ayarlar
  ikonu; altta sürüklenebilir beyaz panel: gün çipleri (>1 gün), sıralı yer satırları
  (kategori ikonu + sıra numarası, ad, gri neden/süre, mavi «Git»), lacivert tam genişlik
  «Rotany hasapla» ve «+ Ýer goş».
- **Yer ekle** paneli: «Ýatyr · Ýer goş · Ýatda sakla» başlığı, arama kutusu, sonuçlar,
  link/koordinat kutusu, kategori satırları.
- **Yer detayı**: görseldeki kart gibi; ad, adres, kategori, ziyaret süresi ±, not, sil.
- **Ayarlar**: dil (Türkmençe/Русский), yol türü (Maşyn/Pyýada), günlük saat, gün başlangıcı.

## Kısıtlar (değişmez)
- Ekranlar yalnızca `AppController` ile konuşur; servisler kod döndürür, çeviri
  `labels.dart`'ta.
- 1–3 kullanıcı; sunucu yok; veri `shared_preferences` JSON (yeni anahtarlar, eski veri
  taşınmaz).
- Android'de Google Play Hizmetleri gerekir (Huawei vb. desteklenmez) — kabul edildi.

## Builder'a bırakılanlar (benim kararlarım)
- Yer fotoğrafı yok, kart yerine kategori ikonu (Places foto ücretli ve gereksiz).
- İnternet kontrolü: Android'de `https://www.google.com/generate_204` 5 sn; web'de atlanır.
- Chrome'da Places/Routes CORS'a takılırsa web önizlemesi tahminle çalışır; Android etkilenmez.

## Ek (2026-12-09): kartsız mod
Kullanıcı Google Cloud'a kart vermemeyi seçti.
- Anahtar yokken harita OpenStreetMap'tir (WGS-84 çevirisiyle).
- Sıralama kuş uçuşu tahminle yapılır; çizgiler kesiklidir.
- Her gün için «Google Maps-da aç» butonu durakları sırayla Google Maps uygulamasında açar.
- Konum Çin dışındaysa kullanılmaz (100 km kuralı kaldırıldı).
- Konum izni 30 sn içinde gelmezse konumsuz devam edilir.

Anahtar eklenirse yukarıdaki Google tasarımı kod değişmeden çalışır.
