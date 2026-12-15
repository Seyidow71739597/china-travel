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
  - sıralama ve yol süresi OpenRouteService (`ORS_API_KEY`, kartsız); o da yoksa kuş uçuşu tahmin
    (2026-12-10 kullanıcı onayı),
  - «Google Maps-da aç» butonu günün rotasını Google Maps uygulamasında açar.
- Tek liste («China»). Gezi listesi, şehirler ve otel rezervasyonu yok.
- Satyn alyş (satın alma / tedarikçi değerlendirme) dördüncü alt sekme (2026-12-11 kullanıcı kararı).
  İstek: `docs/superpowers/specs/2026-12-11-procurement-request.md`; tasarım: `…-procurement-design.md`.
  Bu modül için Word/Excel/PowerPoint dışa aktarma, Word'den cevap alma ve QR ile iki telefon arası
  tek yönlü tam aktarım var (eski «dışa/içe aktarma yok» kararının yerine).
  - Soru kategorileri ve sorular Soraglar'dan (`QuestionGroup`, `QuestionTemplate`); ikinci sistem yok.
  - Bir hattın bütün firmaları aynı soru formu sürümünü alır; yayımlanan sürüm değişmez.
  - QR aktarımında alan telefonun eski verisi, yeni veri tamamen doğrulanmadan silinmez.
  - Liniýa ekranından firmaya «Duşuşyk» (2026-12-15 kullanıcı kararı): Soraglar'ın duşuşyk sistemi, onaylı
    sürümle; cevaplar inceleme ekranından firmanın soru formuna geçer (elle yazılan cevap onaysız değişmez).
- Kitaphana (belge kütüphanesi) yerlerden bağımsız bir ana bölüm (alt sekme). Belgeler
  yerlere çoka-çok bağlanır; `LibraryController` yerleri bilmez (2026-12-11 kullanıcı kararı).
- Soraglar (iş ziyareti soru-cevap) üçüncü alt sekme (2026-12-11 kullanıcı kararı A). Sorular yalnızca
  kullanıcının yazdığı / seçtiği sorulardır; kategoriye göre otomatik soru üretilmez, hazır grup yok.
  `QaController` yerleri yalnızca kimlikle bilir; kayıt `qa_v1`; ziyaretler soruların kopyasını tutar.
- Harita yazıları (2026-12-11 kullanıcı kararı A): Google'ın idari/su/arazi yazıları gizli; eyalet ve
  şehir adları uygulamanın İngilizce katmanı, arayüz dilinden bağımsız. Sınır lacivert, eyaletler mavi-gri.
- Sıralama telefonun konumundan başlar; konum yoksa listenin ilk yerinden. Yerlerin
  kategorisi var (Ýer — varsayılan, Fabrik, Bazar, Market, Restoran, Ofis, Myhmanhana, Başga);
  sitesi olan yer sitenin ikonuyla görünür (2026-12-12 kullanıcı kararı).
- Google ve ORS anahtarları yalnızca git'e girmeyen `keys.json` içinde; koda gömülmez.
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
