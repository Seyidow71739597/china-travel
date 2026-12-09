# Minimalist yeniden tasarım + harita önbelleği + imza — kısa tasarım

## Amaç
Kullanıcı daha şık, minimalist, animasyonlu bir görünüm istedi. Referans: `Design-png/`
(Gojek ekranları — yalnızca stil; logo/marka alınmaz). Ana renk **mavi kalır** (ikonla uyumlu).

## Yaklaşımlar
- Lottie animasyonlarını olduğu gibi kullanmak: be-bold ve hold-to-delete içinde gömülü
  İngilizce yazı var (arayüz yalnızca tk/ru), coffee-options kahve ikonlu, colorful-loading
  ücretli → olduğu gibi kullanılamaz.
- **Seçilen:** yalnızca yazısız `one-click-order` Lottie olarak (maviye boyanmış) kullanılır;
  diğerlerinin hareket fikri kodla (flutter_animate) yeniden yapılır.

## Kararlar (kullanıcı onaylı)
1. İkonlar **Lucide**; kategori başına pastel renk: Fabrik mor, Bazar turuncu, Market yeşil,
   Restoran kırmızı, Ofis mavi, Başga gri. İkonlar pastel zeminli yuvarlak kutucukta.
2. Açılış beyaz: ikon, «Hoş geldiňiz» → «CHINA TRAVEL» kelime kelime zıplar, süzülen ince
   halkalar, pembe→mavi nokta, mavi yükleniyor noktaları; uçak sağ üste uçarak çıkar.
   Android ilk ekranı da beyaz.
3. Ana ekran: başlık yüzen beyaz hap; panelde özet («N ýer · M baryldy») + üç dolgulu yuvarlak
   buton (Goş, Rotany hasapla, Google Maps-da aç).
4. Rota hesaplanınca kısa başarı animasyonu (one-click-order, mavi).
5. Detay kartında «Poz» basılı tutulur: kırmızı dolgu ilerler, dolunca ✓ «Pozuldy».
   Kaydırarak silme kalır.
6. Kategori seçici: renkli kutucuk sırası; seçilen genişleyip adını gösterir.
7. Harita önbelleği kalıcı klasörde (uygulama destek klasörü), 30 gün taze.
8. OpenStreetMap imzası kalır (lisans/kullanım şartı) ama küçük, yarı saydam, sağ altta.

## Builder'a kalanlar
Boşluklar, gölgeler, süreler; ekranlar `AppController` dışında hiçbir şeyle konuşmaz;
metinler ARB'de (tk/ru). Animasyonlar testte `pumpAndSettle` ile bitmeli (sonsuz döngüler
yalnızca açılış ekranında). Başarı animasyonu, Lottie önceden yüklenmemişse gösterilmez.
