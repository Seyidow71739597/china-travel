# Premium harita görünümü — tasarım

Kaynak istek: kullanıcının «CHINA TRAVEL — PREMIUM MAP UI REDESIGN» metni (2026-12-11).

## Amaç
Haritayı Çin'e iş gezisine giden kişi için sade, profesyonel bir görünüme getirmek. Mimari aynı kalır:
ekranlar yalnızca `AppController` ile konuşur; Google birincil, OSM yedek.

## Kararlar
- **Yazılar (kullanıcı kararı: A).** Google'ın kendi yazıları ülke/eyalet görünümünde tamamen gizlenir
  (stil JSON). Şehir görünümünde (zoom ≥ 9) yol ve mekân yazıları geri gelir (Çince olabilir), idari
  yazılar gizli kalır. Eyalet ve şehir adları uygulamanın kendi İngilizce katmanı; dil ayarından bağımsız.
- **Veri.** Sınırlar mevcut `assets/geo/china.json` (Natural Earth 10m, kamu malı). Şehirler Natural
  Earth `ne_10m_populated_places_simple`'dan üretilen `assets/geo/cities.json` (İngilizce `name`).
- **Renkler.** Kara sıcak kırık beyaz, su soluk mavi, Çin çok hafif mavi tonlu, dışarısı nötr soluk.
  Dış sınır lacivert ~3 dp + beyaz hale; uzakta kesikli, yakında düz. Eyaletler mavi-gri ~1 dp, düz.
- **Ad hiyerarşisi.** Ülke: birkaç büyük eyalet. Eyalet: tüm eyalet adları (çakışmasız). Şehir: büyük
  şehir adları, eyalet adları azalır.
- **Eyalet paneli.** Dokununca açık mavi dolgu, alt panelde İngilizce ad, o eyaletteki kayıtlı yer sayısı
  (gerçek veriden; yer GCJ-02 → WGS-84 çevrilip `provinceAt`), yerlerin listesi, kapat.
- **Filtreler.** Kategori satırı; seçilmeyen işaretler soluklaşır, kaybolmaz.
- **Kontroller.** Sağda dikey: konum, pusula (döndürülünce), Çin'e dön.
- **Üst çubuk.** Yarı saydam yuvarlak; arama (eyalet, şehir, kayıtlı yer); Adaty/Sputnik, Карта/Спутник.
- **Alt panel.** Kapalıyken kalan ve gezilen sayısı + tutamak.
- **Animasyon.** Açılışta Çin'e sığdırma, sınırın bir kez çizilmesi, eyalet seçimi ~220 ms, rota çizimi,
  işaret belirmesi, konum bulununca 2–3 nabız (sürekli değil). «Animasyonları azalt» ayarına uyulur.

## Sınırlar (kullanıcıya söylendi)
- OSM yedek haritanın yazıları görüntüye gömülü; gizlenemez.
- «Tüm yazılar İngilizce» yalnızca gerçek telefonda Çin'de doğrulanınca söylenir.

## Aşamalar
1. Görünüm (stil, renkler, sınır, şehir adları, ad seviyeleri, Çin'e sığdırma).
2. Etkileşim (eyalet paneli, filtreler, sağ kontroller).
3. Üst çubuk + arama, alt panel özeti.
4. Animasyonlar, testler, ekran görüntüleri.
