# Minimalist Yeniden Tasarım — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Lucide ikonlu, pastel kategori renkli, animasyonlu minimalist arayüz; kalıcı harita önbelleği; küçük OSM imzası.
**Architecture:** Görsel bileşenler `lib/ui/` altında küçük widget'lar; renk/ikon eşlemesi `labels.dart`; önbellek `main.dart` başlangıcında yapılandırılır (flutter_map'in tekil `BuiltInMapCachingProvider`'ı).
**Tech Stack:** lucide_icons_flutter 4.0.5, lottie 3.8.2, flutter_animate, flutter_map 8.4.
**Spec:** `docs/superpowers/specs/2026-12-09-minimal-redesign-design.md`

## Global Constraints
- Ana renk mavi (`kBlue #2563EB`, `kNavy #0B1533`); metinler yalnızca ARB (tk/ru).
- Ekranlar yalnızca `AppController` ile konuşur. Ajan kullanılmaz. APK derlenmez (kullanıcı «tamam» deyince).
- Testlerde animasyonlar `pumpAndSettle` ile biter; mevcut test anahtarları (`cat-*`, `visited-*`, `open-settings` …) korunur.

## Review Focus
- 9'dan fazla durakta birden çok «Google Maps» bağlantısı → parçalar yine erişilebilir olmalı.
- Rota hatası (lastError) varken başarı animasyonu çıkmamalı.
- Basılı tutma yarıda bırakılırsa silme olmamalı.
- Dar ekranda (360 px) kategori seçici ve aksiyon butonları taşmamalı.
- Web'de önbellek yapılandırması hata vermemeli (noop).

### Task 1: Önbellek + imza
`lib/ui/map/map_cache.dart`: `const kTileFreshAge = Duration(days: 30)`, `Future<void> configureMapCache()` (web'de hiçbir şey; değilse `getApplicationSupportDirectory()/map_tiles` ile `BuiltInMapCachingProvider.getOrCreateInstance(cacheDirectory:, overrideFreshAge: kTileFreshAge)`); `main.dart` `ready` içinde çağırır. İmza: `osm_map_view.dart` sağ altta 9 pt, yarı saydam zemin. Test: home_test'te imza metni var, font ≤ 10.

### Task 2: Lucide + kategori renkleri + kutucuk
`labels.dart`: `categoryIcon` → Lucide; `categoryColor(PlaceCategory) → Color`. `lib/ui/category_tile.dart`: `CategoryTile(category, size)` pastel zemin + renkli ikon. StopRow ve çizelge kullanır. Test: labels_test renk/ikon eşlemesi.

### Task 3: Kategori seçici
`lib/ui/panels/category_picker.dart`: `CategoryPicker(selected, onChanged)`; anahtarlar `cat-<name>`; seçilen genişler + ad. Ekle ve detay ekranında kullanılır. Test: panels_test seçim.

### Task 4: Basılı tutarak sil
`lib/ui/panels/hold_to_delete.dart`: `HoldToDelete(label, onDeleted)`; 900 ms basılı → ✓ + «Pozuldy» → `onDeleted`. Yarıda bırakma iptal. Test: kısa basış silmez, uzun basış siler.

### Task 5: Ana ekran
Yüzen başlık hapı, özet satırı (`placesSummary(n, m)`), üç yuvarlak aksiyon (metinler aynı). Rota başarılıysa `one-click-order` (maviye boyanmış, `assets/lottie/success.json`) bir kez oynar; Lottie önceden yüklenmediyse atlanır. Test: home_test mevcutları + özet metni.

### Task 6: Açılış
Beyaz zemin, kelime animasyonu (`welcome` ARB), halkalar, mavi noktalar, uçuşla çıkış; native splash beyaz. Test: splash_test güncel.

### Task 7: Kalan Material ikonları → Lucide, CLAUDE.md görünüm satırı, analyze/test, web derleme, commit + main.
