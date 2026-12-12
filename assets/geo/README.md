# china.json — Çin sınırı ve eyaletler

- **Kaynak:** [Natural Earth](https://www.naturalearthdata.com/) 10m, GitHub
  `nvkelso/natural-earth-vector` (`ne_10m_admin_0_countries`, `ne_10m_admin_1_states_provinces`).
- **Lisans:** kamu malı (public domain); atıf zorunlu değil.
- **Görüş:** uluslararası fiilî sınır (Natural Earth varsayılanı). Dış sınır = CHN + Hong Kong + Macau;
  Tayvan yok.
- **İçerik:** 31 eyalet, Hong Kong, Macau, Paracel Islands; İngilizce adlar (`name_en`).
  Koordinatlar WGS-84, `[lng, lat]`, ~2 km sadeleştirilmiş (≈11 bin nokta, ≈190 KB).
- **Yeniden üretme:** `python tool/make_china_geo.py <ne_klasoru> assets/geo/china.json` (shapely gerekir).

# cities.json — İngilizce şehir adları

- **Kaynak:** Natural Earth 10m `ne_10m_populated_places_simple` (GitHub `nvkelso/natural-earth-vector`,
  master, 2026-12-11'de indirildi). **Lisans:** kamu malı.
- **İçerik:** Çin + Hong Kong + Macau; önem (`scalerank`) ve nüfusa göre ilk 60 şehir + bütün eyalet
  başkentleri = 64 şehir. Ad İngilizce (`nameascii`); «Shenyeng» → «Shenyang» düzeltildi. Yiwu kaynakta yok.
  Koordinatlar WGS-84, 3 ondalık. Kıyıdaki birkaç şehir (Xiamen, Wenzhou, Macau) sadeleştirilmiş sınırın
  hemen dışına düşer; bu beklenen bir durum.
- **Yeniden üretme:** `python tool/make_china_cities.py <places.geojson> assets/geo/cities.json`.
