# Belgeden sorag al (PPTX → Soraglar) — kısa tasarım

2026-12-12, kullanıcı kararı: «Dosya = grup, slayt = etiket».

## Amaç
Kullanıcının hazırladığı PowerPoint soru listeleri (`PPTX/` örnekleri) tek tek yazılmadan Soraglar
kütüphanesine alınsın. Kural korunur: yalnız kullanıcının onayladığı sorular eklenir, otomatik soru yok.

## Örneklerden çıkan yapı
- Sorular tablolarda: başlık satırında «Sorag» sütunu (`№ | Sorag | 1-nji firma jogaby | …`).
- Slayt başlığı (`ph type=title`) bölüm adı; ilk slayt başlığı sunumun adı.
- «Biziň talabymyz» tabloları (`Nämä seretmeli | ✗ | ✓`) ve bilgi sunumları soru değildir: «Sorag»
  sütunu olmadığı için alınmaz.

## Yaklaşımlar
1. **Tablodaki «Sorag» sütunu (seçilen).** Kesin, örneklerin hepsine uyar; yanlış soru üretmez.
2. Soru işaretiyle biten her paragraf: bilgi slaytlarından da yanlış satırlar toplar.
3. Kullanıcıya sütun seçtirmek: gereksiz adım; örneklerde sütun adı hep aynı.

## Davranış
- Soraglar → «Resminamadan sorag al» → PPTX seçilir (kopyası tutulmaz).
- Okuyucu (`services/office/pptx_questions.dart`): slayt sırası `presentation.xml`'den; başlık
  hücresi «Sorag» / «Вопрос» / «Question» olan sütunun boş olmayan hücreleri soru; çok paragraflı
  hücre boşlukla birleşir. Bölüm = slayt başlığı; başlıksız slaytta bölüm boş, etiket konmaz.
- Önizleme ekranı: grup adı (sunum adıyla dolu; aynı adlı grup varsa ona eklenir), cevap türü
  (bütün sorular için, varsayılan uzun metin), bölümlere göre liste, her soruda seçim kutusu ve
  metni düzeltme. Kütüphanede aynı metinli soru varsa «Eýýäm bar» ve seçilmemiş gelir.
- Onay: seçilen sorular tek kayıtla eklenir (`QaController.importQuestions`), etiket = bölüm adı.
- Soru bulunmazsa / dosya bozuksa / PPTX değilse açıklayıcı hata, hiçbir şey eklenmez.

## Kapsam dışı
Word/PDF'ten soru alma (örnek yok), seçenekli soru üretme.
