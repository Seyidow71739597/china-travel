# Soraglar: kabul ölçütleri (✓/✗), grup seçimi, yerden bağımsız görüşme — kısa tasarım

2026-12-12, kullanıcı kararları: ✓/✗ cevaptan ayrı bir işaret (yol A); kriterli soru tablodaki gibi görünsün;
soru seçiminde grup seçimi; soruları yer seçmeden istediği zaman cevaplayabilsin.

## Neden
Sunumlardaki «№ | Nämä seretmeli | ✗ Kabul edip bilmeýäris | ✓ Kabul edýäris» tabloları (6 sunumda 103 satır)
firmayı değerlendirme ölçütleri. Firmanın söylediği cevap, ✓/✗ ise kullanıcının kararı; ikisi ayrı tutulur.

## Yaklaşımlar
- **A (seçilen):** ✓/✗ her cevabın yanında ayrı işaret (`QuestionAnswer.verdict`). Firmaya giden Word formuna
  yalnız soru gider; değerlendirme bizde kalır.
- B: ✓/✗ yeni cevap türü. Word formunda firmaya «kabul mü» diye sorulmuş olurdu; reddedildi.

## Davranış
- Soru şablonu ve görüşmedeki kopyası iki metin taşır: `reject` (✗) ve `accept` (✓). İkisinden biri doluysa
  soru «kriterli».
- İçe aktarma: başlığında «Nämä seretmeli» (ru «На что смотреть») sütunu olan tablolar da okunur; o hücre soru
  adı, «Kabul edip bilmeýäris»/✗ (ru «Не принимаем») ve «Kabul edýäris»/✓ (ru «Принимаем») sütunları ölçüt.
  Aynı ad + aynı ölçütler kütüphanede varsa seçilmemiş gelir (aynı ad farklı ölçütle yeni sorudur).
- Görüşme ekranında kriterli soru tablo satırı gibi: üstte numara ve ad, altında yan yana kırmızı ✗ ve yeşil ✓
  kutuları (metinleriyle); kutuya dokununca o işaret seçilir, yeniden dokununca kalkar. Altında normal cevap
  alanı, bellik, ekler. İşaret verilmiş soru cevaplanmış sayılır. Kilitli görüşmede değişmez.
- Görüşme özetinde ✓ ve ✗ sayıları.
- Soru düzenleyicide iki isteğe bağlı alan (✗ / ✓), elle yazılan soru da kriterli olabilir.
- Soru seçme listesi (yere ekleme ve yeni görüşme): gruplara ayrılmış, grup başında «hepsini seç» kutusu, arama.
- Soraglar → Duşuşyklar: «Täze duşuşyk» → soru seç (grup seçimiyle) → isteğe bağlı ad → görüşme hemen başlar.
  Yere bağlı değildir (`locationId` boş); listelerde yer adı yerine görüşme adı görünür.

## Kapsam dışı
✓/✗'nin Satyn alyş puanlamasına ve Word/Excel raporlarına taşınması.
