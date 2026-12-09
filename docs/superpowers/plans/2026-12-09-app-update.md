# Uygulama İçi Güncelleme — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ayarlar'dan GitHub'daki son sürümü kontrol edip notları göstermek ve isteğe bağlı olarak uygulama içinden indirip kurmak.

**Architecture:** `UpdateService` GitHub API'den son sürümü okur ve kod döndürür. `AppController` durumu tutar, indirmeyi bir `UpdateInstaller` arayüzüne bırakır (Android: `ota_update`, web: bağlantıyı aç). Ayarlar ekranı yalnızca controller ile konuşur.

**Tech Stack:** Flutter, `http` (var), `package_info_plus`, `ota_update`.

**Spec:** `docs/superpowers/specs/2026-12-09-app-update-design.md`

## Global Constraints
- Depo: `Seyidow71739597/china-travel-releases`; API `https://api.github.com/repos/Seyidow71739597/china-travel-releases/releases/latest`, token yok.
- Arayüz metinleri yalnızca Türkmence/Rusça, ARB'de; servis metin değil kod döndürür.
- Kontrol yalnızca Ayarlar butonuyla; otomatik kontrol yok.
- İmza anahtarı ve parolası git'e girmez.
- Ajan (subagent) kullanılmaz.

## Review Focus
- Etiket `v1.0.10` ile `1.0.9` karşılaştırması (metin değil sayı) → yeni sayılmalı.
- Release'te `.apk` asset'i yoksa → `error` değil `upToDate` da değil: `error` (indirilemez).
- Ağ hatası / 404 (henüz release yok) → `error`, uygulama çökmez.
- Notlarda istenen dil bölümü yoksa → tüm metin gösterilir.
- İndirme sırasında ikinci «Ýükle» basışı → yok sayılır.

---

### Task 1: UpdateService

**Files:** Create `lib/services/update_service.dart`; Test `test/update_service_test.dart`

**Interfaces — Produces:**
- `int compareVersions(String a, String b)` (`v` öneki atılır, `+build` atılır, sayısal).
- `String notesFor(String body, String lang)` (`## tk` / `## ru` bölümleri).
- `class UpdateInfo { String version; String notes; String apkUrl; }`
- `enum UpdateStatus { upToDate, available, error }`
- `class UpdateResult { UpdateStatus status; UpdateInfo? info; }`
- `class UpdateService { UpdateService({http.Client? client}); Future<UpdateResult> check(String currentVersion); }`

- [ ] Test: `compareVersions('v1.0.10','1.0.9') > 0`, `('1.0.0+3','v1.0.0') == 0`, `('1.2','1.2.1') < 0`.
- [ ] Test: `notesFor("## tk\n- A\n## ru\n- Б", 'ru') == '- Б'`; bölüm yoksa tüm metin (trim).
- [ ] Test (MockClient): 200 + `tag_name v1.1.0` + apk asset → `available`, info.apkUrl; aynı sürüm → `upToDate`; apk yok → `error`; 404 / exception → `error`.
- [ ] Kırmızıyı gör, uygula, yeşil.

### Task 2: Controller

**Files:** Modify `lib/state/app_controller.dart`, `test/app_controller_test.dart`

**Interfaces:**
- Consumes Task 1.
- Produces: `abstract class UpdateInstaller { Stream<double> install(String apkUrl); }` (0..1 ilerleme; hata → stream error) in `lib/services/update_installer.dart` + `OtaUpdateInstaller` (Android) / web'de `openUrl`.
- Controller: ctor `UpdateService? updates, UpdateInstaller? installer, Future<String> Function()? appVersion`;
  fields `String appVersion`, `bool checkingUpdate`, `UpdateResult? update`, `double? downloadProgress`, `bool downloadFailed`;
  `Future<void> checkUpdate()`, `Future<void> installUpdate()` (indirme sürerken ikinci çağrı yok sayılır).

- [ ] Test: checkUpdate → update.status available; installUpdate ilerlemeyi yansıtır, bitince progress 1; ikinci çağrı tek kurulum; stream hatası → downloadFailed.
- [ ] Kırmızı → uygula → yeşil.

### Task 3: Ayarlar ekranı + metinler

**Files:** Modify `lib/ui/settings/settings_screen.dart`, `lib/ui/labels.dart`, ARB (gen_arb2.py); Test `test/panels_test.dart`

ARB anahtarları: `checkUpdate` (Täzelenmäni barla / Проверить обновление), `currentVersion(v)` (Wersiýa: {v} / Версия: {v}), `upToDate` (Siz iň täze wersiýada / У вас последняя версия), `updateAvailable(v)` (Täze wersiýa: {v} / Новая версия: {v}), `downloadUpdate` (Ýükle / Скачать), `downloading(p)` (Ýüklenýär… {p}% / Загрузка… {p}%), `updateError` (Täzelenmäni barlap bolmady / Не удалось проверить обновление), `downloadError` (Ýükläp bolmady / Не удалось скачать).

- [ ] Widget test: kontrol butonu `check-update`; available → sürüm, notlar, `download-update` butonu; basınca installer çağrılır; upToDate → metin.
- [ ] Kırmızı → uygula → yeşil; `flutter analyze` temiz.

### Task 4: Android yapılandırma + imza + sürüm 1.0.0

**Files:** `android/app/src/main/AndroidManifest.xml` (REQUEST_INSTALL_PACKAGES, ota_update FileProvider), `android/app/src/main/res/xml/` (gerekirse), `android/app/build.gradle.kts` (key.properties varsa release imzası), `pubspec.yaml` `version: 1.0.0+1`.

- [ ] `keytool` ile `android/app/upload-keystore.jks`, rastgele parola `android/key.properties` (ikisi gitignore'da — doğrula).
- [ ] `flutter build apk --release --dart-define-from-file=keys.json` → başarılı; `apksigner verify --print-certs` debug değil.

### Task 5: Yayın
- [ ] Açık depo `Seyidow71739597/china-travel-releases` (gh ile), `v1.0.0` release: APK + tk/ru notlar.
- [ ] Uygulamadaki API adresinden `curl` ile release okunuyor, apk asset var.
