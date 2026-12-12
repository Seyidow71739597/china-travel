# İş soruları ve cevaplar (Soraglar) — tasarım

Kaynak: kullanıcının «BUSINESS QUESTION & ANSWER MANAGEMENT MODULE» metni (2026-12-11).

## Kararlar
- **Giriş (kullanıcı kararı A):** alt menüde üçüncü sekme — Karta | Kitaphana | Soraglar.
- **Soruları uygulama üretmez.** Kategoriye göre otomatik soru yok; hazır grup yok.
- **Izgara görünümü yok** (öneri, itiraz edilmedi): sorular metin ağırlıklı, yalnızca liste.
- **Depolama:** `shared_preferences` JSON, yeni anahtar `qa_v1` (`templates`, `groups`,
  `locationQuestions`, `visits`). Mevcut veriye dokunulmaz; taşıma gerekmez. Bozuk kayıt
  `qa_v1_corrupt` anahtarına yedeklenir, uygulama boş modülle açılır.
- **Kimlikler:** her varlıkta kalıcı `id` (uuid). Dizi sırası ve başlık kimlik değildir.
- **Anlık görüntü:** ziyaret başlarken seçilen sorular ziyaretin içine kopyalanır
  (başlık, açıklama, tür, seçenekler, zorunlu, öncelik, sıra, kaynak soru id). Şablon düzenlemesi ya
  da silinmesi geçmişi değiştirmez.
- **«Yalnız bu yere» sorusu:** `inLibrary = false` şablon. Paylaşılan soruyu bir yerden «yalnız bu
  yer için» düzenlemek şablonu kopyalar ve o yerin bağlantısını kopyaya çevirir.
- **Silme:** kütüphaneden silinen soru arşivlenir (`active = false`), yerlere atanmışsa o atamalar
  kalkar; ziyaret geçmişi dokunulmaz.
- **Cevap:** tip güvenli `AnswerValue` (sealed): YesNo (hawa/ýok/degişli däl), metin, sayı + birim,
  tek seçim (seçenek id), çok seçim (id listesi), tarih. Cevapsız = değer yok (`null`); «ýok» ile
  karışmaz. Diğer türlerde «degişli däl» ayrı işaret. «Täzeden gerek» (follow-up) ayrı bayrak +
  tarih + not + tamamlandı.
- **Ek:** fotoğraflar mevcut `PhotoService` ile (aynı klasör); belgeler Kitaphana kimliğiyle
  bağlanır, dosya kopyalanmaz. Yeni belge önce `LibraryController.importDocs` ile Kitaphana'ya girer.
  Cevaptan kaldırmak yalnız bağlantıyı siler. Kitaphana soru modülünü bilmez.
- **Yer silinince:** yerin soru atamaları kalkar; ziyaretler (yer adının kopyasıyla) kalır.
- **İlerleme:** tamamlanan = cevaplı + degişli däl. Zorunlu kalan sayısı ayrıca.
- **Karşılaştırma:** iki ziyarette aynı kaynak soru id'sine sahip sorular yan yana.

## Aşamalar
1. Model, depolama, `QaController` (testli).
2. Soru kütüphanesi ekranları (sekme, oluştur/düzenle, ayrıntı, gruplar, arama).
3. Yer soruları (yer detayında bölüm, ata, yalnız bu yere oluştur, sıralama, paylaşılan düzenleme).
4. Ziyaretler (başlat, durumlar, anlık görüntü, geçmiş).
5. Cevaplar ve ekler (tür formları, otomatik kayıt, not, fotoğraf, belge).
6. Özet, karşılaştırma, genel arama, bekleyen follow-up listesi.
7. Son testler, README.
