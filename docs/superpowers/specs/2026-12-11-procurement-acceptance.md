# Satyn alyş — kabul listesi (istek § 18)

Durum: 2026-12-12, 13. aşama. Her madde onu kanıtlayan teste bağlı (`test/…`).
✅ test var ve geçiyor · ⏳ gerçek cihaz / internet gerekiyor.

## Taslama ve üpjünçiler
- ✅ Birden çok taslama — `procurement_controller_test` «proje: ad zorunlu…», `proc_screen_test`.
- ✅ Taslamada birden çok liniýa — «hatlar: proje içinde oluşturulur…», `proc_lines_test`.
- ✅ Her liniýanın kendi üpjünçi listesi — `proc_lines_test` «liniýa: täze üpjünçi goşulýar…».
- ✅ Aynı firma aynı taslamada iki liniýaya girmez / başka taslamada kullanılır / kopya yok —
  «bir firma aynı projede yalnız bir hatta; başka projede serbest; kopya oluşmaz».

## Soragnamalar
- ✅ Soraglar kategorileri kullanılır, otomatik soru yok, kategoriler birleşir, tek tek seçilir —
  «soru formu: kütüphaneden eklenir…», `proc_form_test` «soragnama: kategoriýa we aýry soraglar…».
- ✅ Bir liniýanın bütün firmaları aynı sürüm; sonraki değişiklik eskiyi bozmaz — «yayımlanan sürüm
  donar…», «Word gönderimi: son yayımlanan sürümle…», «kütüphaneden silinen soru…».

## Word
- ✅ DOCX ve firmaya özel DOCX — `questionnaire_docx_test`, `proc_word_test`.
- ✅ Doldurulmuş DOCX alınır, sabit kimlikle eşleşir — `answer_import_test`, `proc_import_test`.
- ✅ Önizleme, belirsiz eşleşmeyi düzeltme, sessiz üzerine yazma yok — `proc_import_test`
  «jogaby al: barlag ekrany, öňki/täze saýlamak…», «tassyklanýança hiç zat saklanmaýar».
- ✅ Asıl belge saklanır — «cevaplar: … ekler ve belge korunur».

## Baha bermek
- ✅ Karşılaştırma, eksik cevap ayrı, sayılar doğru — `comparison_test`, `proc_compare_test`.
- ✅ Farklı para birimi sessizce eşitlenmez — `comparison_test` «deňeşdirilýän bahalar…», «kurs ýok bolsa null».
- ✅ Ağırlıklar, eksik puanlama işaretli — `comparison_test` «agramlar 100%…», «ölçütsiz baha doly däl».
- ✅ Liniýa başına tek kazanan; reddedilen teklifler kalır — «karar: tek kazanan…», `proc_decision_test`.

## Media we hasabatlar
- ✅ Foto, video, belge ekleri — «medya: …», «cevap ekleri: …», `media_test`, `media_widgets_test`.
- ⏳ Video çevrimdışı oynatma — `video_player` yerel dosya; gerçek telefonda denenmeli.
- ✅ Word dışa/içe, Excel, PowerPoint; hepsi Kitaphana'da — `proc_reports_test`,
  `proc_reports_widget_test`, `office_writers_test` (ayrıca Word/Excel/PowerPoint'te açıldı).

## QR geçirmek
- ✅ Geçici QR, doğrulama, uyumluluk, boyut, yer kontrolü — `transfer_core_test`, `transfer_io_test`
  «nädogry açar», «shema deň däl», `transfer_screen_test` «ýer ýetmese».
- ✅ Bütün kayıtlar ve foto/video/belge dosyaları, SHA-256 — «doly geçiriş: faýllar we ýazgylar birmeňzeş».
- ✅ Doğrulamadan sonra değiştirme; eski dosya/kayıt sonra silinir; hata eski veriyi bozmaz —
  «bitewilik bozulsa…», «çalyşmak şowsuz bolsa…», «programma çalyşmanyň ortasynda ýapylsa…».
- ✅ İki telefonda başarı yalnız onaydan sonra — «ugratmak we almak: … iki tarapda hem tamamlandy».
- ⏳ İnternetsiz iki gerçek telefon (Wi-Fi / hotspot) — testler yerel ağ (loopback) üzerinde.

## Öňki işler
- ✅ Harita, yerler, rotalar — `map_*`, `location_test`, `route_*`, `home_test`, `panels_test`.
- ✅ Soraglar, Kitaphana, foto/dosyalar — `qa_*`, `library_*`, `files_test`.
- ✅ Türkmence ve Rusça — `labels_test` ve ekran testlerindeki `ru` senaryoları.
- ⏳ APK derlemesi — `flutter build apk --release` internet/VPN gerektiriyor (Gradle bağımlılıkları,
  CameraX); 2026-12-12'de ağ kapalı olduğu için yapılamadı. `flutter build web` geçiyor.
