# CLAUDE.md

**Önce `README.md` dosyasını oku.** Plan, teknik kararlar, dosya yapısı ve durum orada.
Tasarım: `docs/superpowers/specs/2026-12-09-china-travel-google-design.md`.

## Kullanıcı ve iletişim
- Kullanıcıyla **Türkçe** konuş.
- Uygulama arayüzü **Türkmence (varsayılan, Latin) ve Rusça**. Arayüze Türkçe metin
  koyma; metinler `lib/l10n/app_tk.arb` ve `app_ru.arb` içinde.
- Uygulamayı 1–3 kişi kullanacak. Sunucu, hesap sistemi ya da ölçekleme ekleme; basit tut.
- Görünümü değiştiren işlerden önce kullanıcıya haber ver. Görünüm örneği
  `Design-png/` (Gojek ekranları, yalnızca stil): açık zemin, beyaz yuvarlak kartlar,
  dolgulu yuvarlak aksiyon butonları, pastel kategori kutucukları. Ana renk **mavi**.
  İkonlar **Lucide** (`lucide_icons_flutter`); animasyonlar `flutter_animate`.
- Değişiklikleri mümkünse Chrome'da göster:
  `flutter run -d chrome --dart-define-from-file=keys.json`.

## Değiştirilmemesi gereken kararlar
- Anahtar varsa harita, arama ve rota servisi **Google**: `google_maps_flutter`,
  Places API (New), Routes API. Amap kullanılmıyor.
- Kullanıcı şu an kartsız, yani anahtarsız kullanıyor:
  - harita OpenStreetMap (`flutter_map`),
  - sıralama kuş uçuşu tahmin,
  - «Google Maps-da aç» butonu günün rotasını Google Maps uygulamasında açar.
- Tek liste («China»). Gezi listesi, şehirler, otel ve dışa/içe aktarma yok.
- Sıralama telefonun konumundan başlar; konum yoksa listenin ilk yerinden. Yerlerin
  kategorisi var (Fabrik, Bazar, Market, Restoran, Ofis, Başga).
- Google anahtarı yalnızca git'e girmeyen `keys.json` içinde; koda gömülmez.
- Uygulama içi koordinatlar **GCJ-02**.
  - Uydu görünümünde çizim için WGS-84'e çevrilir (`ui/map/map_points.dart`).
  - Dönüşümler `lib/services/geo.dart` içinde.
- Ekranlar yalnızca `lib/state/app_controller.dart` ile konuşur.
  - Servisler metin değil kod döndürür (`PlanWarning`, `AppError`, `StopReason`).
  - Çeviri `lib/ui/labels.dart` içinde.

## Komutlar
```
flutter pub get
flutter test
flutter analyze
flutter build apk --release --dart-define-from-file=keys.json
```
