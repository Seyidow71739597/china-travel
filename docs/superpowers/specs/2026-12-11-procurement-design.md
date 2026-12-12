# Satın alma ve tedarikçi değerlendirme (Satyn alyş) — tasarım

Kaynak: `2026-12-11-procurement-request.md` (kullanıcının özgün isteği, değiştirilmeden).
Kullanıcı kararı (2026-12-11): CLAUDE.md'deki «dışa/içe aktarma yok» kararıyla çakışma sorun değil;
Word/Excel/PowerPoint dışa aktarma, Word'den cevap alma ve QR ile tam aktarım yapılacak.

## Mevcut yapı (1. aşama incelemesi)
- Durum: `AppController` → `library` (`LibraryController`), `qa` (`QaController`). Ekranlar yalnız
  `AppController` ile konuşur. Kayıt: `shared_preferences` JSON (`places_v3`, `plan_v3`, `trip_v1`,
  `library_v1`, `qa_v1`, ayarlar). `QaController` toplu kayıt (art arda değişiklik tek yazma).
- Soru kategorileri = `QuestionGroup` (`qa.groups`); sorular = `QuestionTemplate` (tek `groupId`).
  Cevap türleri: `AnswerValue` (sealed) + `QuestionAnswer` (not, degişli däl, ekler).
- Dosyalar uygulama klasöründe: `photos/` (`PhotoService`), `files/` (Kitaphana), kapaklar.
  Modellerde **mutlak yol** tutuluyor → cihaz aktarımında yollar yeniden yazılmalı (aşağıda).
- Projede zaten (dolaylı) bulunan paketler: `archive`, `xml`, `crypto`, `image`, `path`.

## Kararlar
- **Giriş:** alt menüde dördüncü sekme «Satyn alyş» / «Закупки» (Karta | Kitaphana | Soraglar |
  Satyn alyş). İçinde: Taslamalar (projeler), Üpjünçiler (tedarikçiler). Proje → hatlar → hat ayrıntısı
  (Umumy, Soragnama, Üpjünçiler, Jogaplar, Teklipler, Deňeşdirme, Baha, Karar).
- **Ayrı denetleyici:** `ProcurementController` (`AppController.procurement`), kayıt `proc_v1`,
  `QaController` gibi toplu kayıt ve bozuk kayıt yedeği (`proc_v1_corrupt`). Şirket profili de burada.
- **Soru sistemi yeniden kullanılır:** kategori = `QuestionGroup`, soru = `QuestionTemplate`. İkinci
  kategori sistemi yok, otomatik soru yok. Hat soru formu kütüphaneden kategori/tek tek seçilerek kurulur;
  gerekirse yeni soru kütüphaneye eklenir (mevcut düzenleyici).
- **Birim:** `QuestionTemplate`'e isteğe bağlı `unit` alanı eklenir (sayı soruları; Word'de gösterilir).
  Eski kayıtlar etkilenmez (alan yoksa boş).
- **Soru formu sürümleri:** hat başına `LineQuestionnaire` ve sürümler (`QuestionnaireVersion`: no,
  tarih, soru anlık görüntüleri — kaynak soru id, metin, tür, seçenekler, sıra, zorunlu, birim).
  Taslak sürüm düzenlenebilir; **yayımlanınca** (ilk Word çıktısı ya da ilk cevap) dondurulur. Sonraki
  değişiklik yeni sürüm açar. Hattın bütün firmaları aynı (güncel yayımlanmış) sürümü alır; her cevap
  seti hangi sürüme verildiğini saklar. Firmaya özel ek soru ayrı listede, «goşmaça» işaretli,
  ortak karşılaştırmaya girmez.
- **Tedarikçi:** merkezi kayıt (`Supplier`), isteğe bağlı yer bağlantısı (`placeId`). Hat ataması ayrı
  (`LineSupplier`). **Kural:** bir firma aynı projede yalnız bir hatta; başka projede serbest. İhlal →
  açık uyarı, kopya oluşturulmaz.
- **Cevaplar:** `SupplierSubmission` = proje + hat + firma + sürüm; soru id → `QuestionAnswer`
  (mevcut tür, not, ekler). Elle giriş mevcut cevap kartıyla (duşuşyk ekranındaki kart ortak widget'a
  çıkarılır). Firma A'nın cevabı yapısal olarak B'ye karışamaz (ayrı kayıt).
- **Word soru formu (DOCX):** `archive` + `xml` ile elle OOXML. Her soru: görünür numara, metin, görünür
  referans (`[Q-xxxxxxxx]`) ve cevap alanı olarak **içerik denetimi** (`w:sdt`, etiket = soru id).
  Belgeye sürüm ve form id'si özel özellik olarak yazılır. Paket gerekmez.
- **Word'den cevap alma:** önce `w:sdt` etiketleri, yoksa görünür `[Q-…]` referansı ile eşleşir; sıra
  tek başına kullanılmaz. İnceleme ekranı: eşleşen, eksik, tanınmayan, belirsiz, üzerine yazılacak.
  Değerler türe göre çözülür (Hawa/Ýok/Да/Нет/Yes/No, sayı, tarih, seçenek metni); çözülemeyen
  «belirsiz» kalır. Kullanıcı onaylamadan hiçbir şey kaydedilmez; çakışmada eski cevap seçim yapılana
  kadar korunur. Gelen DOCX Kitaphana'ya girer ve cevap setine bağlanır. Hatalı dosyada çökme yok.
- **Teklif:** `Quotation` (no, tarih, geçerlilik, kalemler: ekipman, nakliye, kurulum, devreye alma,
  eğitim, vergi/diğer; ödeme, teslim, garanti, not, belge). Her tutar kendi para birimiyle (`Money`).
  Projede karşılaştırma para birimi + elle kur; kur yoksa farklı para birimleri toplanmaz/sıralanmaz.
- **Karşılaştırma:** aynı sürümün soruları yan yana; eksik = «Ýok jogap» (asla 0/Ýok değil); sayılar
  yalnız aynı birimde sayısal sıralanır; uzun metin açılır hücre; ekler simgeyle. Farklı sürümler:
  ortak / yalnız bazı firmalarda / eski sürümde olmayan ayrı gösterilir.
- **Puanlama:** hat başına ölçütler (ad, ağırlık %, yön: yüksek iyi / düşük iyi), ölçek 1–5 ya da
  1–10. Puan elle + açıklama; serbest metin otomatik puanlanmaz. Ağırlık toplamı 100 değilse ya da puan
  eksikse sıralama «tamamlanmadı» olarak işaretlenir; eksik puan 0 sayılmaz.
- **Karar:** hat başına tek kazanan; onay ekranı (puan, fiyat, güçlü/zayıf yanlar, diğer firmalar, not).
  Karar kaydı: firma, hat, tarih, not, sürüm, puan özeti. Yeniden açma onaylı ve kayıtlı (eski karar
  geçmişte kalır). Kaybeden firmalar ve teklifleri silinmez.
- **Medya:** ek türlerine **video** eklenir (kamera / galeri, `image_picker` zaten var). Uygulama içinde
  oynatma `video_player` (yeni paket). Dosyalar `videos/` klasörüne kopyalanır, aynı dosya ikinci kez
  kopyalanmaz (yol paylaşılır). Boyut ve süre gösterilir; depolama bilgisi Sazlamalar'daki karta eklenir.
  **Video sıkıştırma yok** (isteğe bağlıydı; ffmpeg gibi çok büyük paket ister) — kayıt olduğu gibi kalır.
- **Raporlar:** DOCX (soru formu, firma cevapları, teklif, karar), XLSX (proje özeti + hat başına sayfa,
  sayılar sayı hücresi), PPTX (yönetim sunumu, istenen 12 slayt düzeni) — hepsi `archive` + `xml` ile
  elle; uydurma değer yok, eksik «—». Üretilen dosyalar Kitaphana'ya eklenir.
- **QR ile tam aktarım (tek yönlü klon):**
  - **Taşıma:** aynı Wi-Fi ya da bir telefonun erişim noktası (hotspot) üzerinden yerel bağlantı
    (`dart:io` HTTP sunucusu gönderende). İnternet ve bulut gerekmez. Nearby Connections kullanılmaz:
    Google Play hizmetleri ve çok sayıda izin ister; yerel ağ her Android'de çalışır. Taşıma ayrı bir
    servis arkasında (`TransferTransport`), ileride değiştirilebilir.
  - **QR içeriği:** yalnız oturum bilgisi — IP, port, tek kullanımlık anahtar, uygulama ve veri şeması
    sürümü. Dosya ya da veri yok, API anahtarı yok. QR üretme `qr_flutter`, okuma `mobile_scanner`
    (yeni paketler).
  - **Kapsam:** bütün kullanıcı verisi (yerler, plan, gezi, Kitaphana, Soraglar, Satyn alyş, şirket
    profili, kullanıcı ayarları) + bütün dosyalar (`photos/`, `files/`, `videos/`, kapaklar, raporlar).
    Hariç: güncelleme dosyaları/bayrakları, harita önbelleği, cihaz izinleri, konum açıklama bayrağı.
  - **Yollar:** gönderen yolları uygulama klasörüne göre göreli yazar; alan kendi klasörüne çevirir.
  - **Güvenli değiştirme (kullanıcının özel notu):** alan taraf QR okuyunca hiçbir şey silmez. Sıra:
    gönderende anlık görüntü + SHA-256 → alanda geçici klasöre parça parça indirme (yarıda kalırsa
    kaldığı yerden, HTTP Range) → her dosya özeti doğrulanır → kayıtlar ve bağlantılar doğrulanır →
    eski veri yedeklenir (klasör yeniden adlandırma + ayar JSON'u) → değiştirme → doğrulama →
    onay → eski yedek ve gönderende olmayan dosyalar silinir → gönderene doğrulanmış «tamam».
    Herhangi bir adımda hata: eski veri geri yüklenir, başarı gösterilmez, yeniden denenebilir.
  - Sürüm/şema uyuşmazsa hiçbir şey değişmez, hangi telefonun güncellenmesi gerektiği yazılır.
  - Arayüzde açıkça: tek yönlü değiştirme, sürekli eşitleme değil.

- **3. aşama kararları (uygulama sırasında):**
  - Proje «Tamamlandy» ya da «Arhiwde» ise **kilitli**: aday eklenmez/çıkarılmaz. Arşivdeki hat da salt okunur.
  - «Bir firma bir hat» kuralı arşivdeki hatları da sayar (hat geri açılınca çakışma doğmasın).
  - Hat silinince yalnız hat ve aday atamaları gider; firma kayıtları kalır (onay penceresi sayıyı söyler).
    Sonraki aşamalarda cevap/teklif/karar kaydı olan hat silinemeyecek (yalnız arşiv).
  - Bir hatta aday olan firma silinemez, arşivlenir.
  - Firmanın fotoğraf/video/belgeleri 10. aşamada eklenir; şimdilik metin alanları ve harita yeri bağlantısı.
  - Bütçe serbest yazılır («1 200 000», «1,200,000.5», «1500,5»); para birimi büyük harfe çevrilir.

- **4. aşama kararları (uygulama sırasında):**
  - Taslak, kütüphanedeki sorunun güncel metnini gösterir; «Wersiýany tassykla» ile donar. Kütüphaneden
    silinen soru taslakta son kopyasıyla kalır.
  - Yayımlanmış formda yapılan ilk değişiklik, son sürümün kopyasından yeni taslak açar; «Garalamany ýatyr» taslağı atar.
  - Aynı kaynak soru bir hatta bütün sürümlerde aynı kimliği taşır (Word referansı ve karşılaştırma için).
  - Yayımlama şimdilik elle. 5. ve 7. aşamada ilk Word çıktısı ya da ilk cevap, taslak varsa kullanıcıya sorarak
    yayımlar; firmalar her zaman son yayımlanan sürümü alır.
  - Firmaya özel ek sorular eklendiği andaki kopyadır, sürümlenmez; 5. aşamada o firmaya Word gidince kilitlenecek.
  - Birim yalnız sayı sorularında (`QuestionTemplate.unit`); eski kayıtlarda boş.
  - Kilitli projede ya da arşivdeki hatta form değişmez. Hat silinince formu da silinir (henüz cevap kaydı yok).

- **5. aşama kararları (uygulama sırasında):**
  - Word her zaman hattın son yayımlanan sürümüyle hazırlanır. Taslak varsa sorulur: «Tassykla we taýýarla» ya da
    «N-nji wersiýa bilen». Her hazırlama bir gönderim kaydıdır (`FormIssue`: firma, sürüm, tarih, Kitaphana belgesi).
  - Etiketler: `ct:q:<soru id>` (ortak), `ct:x:<soru id>` (ek soru); alias ve görünür referans `Q-xxxxxxxx`.
    Özel özellikler: `ct.schema`, `ct.kind=questionnaire`, `ct.projectId`, `ct.lineId`, `ct.supplierId`,
    `ct.version`, `ct.issueId`. Cevap alanı zengin metin içerik denetimi (birden çok paragraf yazılabilir),
    başta yer tutucu (`w:showingPlcHdr`). 6. aşamada yer tutucu boş cevap sayılır.
  - Belgedeki sabit metinler uygulamanın dilinde (Türkmence / Rusça); soru metinleri kullanıcınınki.
  - Word dosyası Kitaphana'ya eklenir; «Telefona sakla» sistemin kaydetme penceresini açar (`file_picker.saveFile`,
    yeni paket yok). Doğrudan paylaşma (WeChat vb.) için `share_plus` gerekir; şimdilik yok.
  - Word gönderilmiş firmanın ek sorusu silinemez (cevabı gelebilir); yeni ek soru eklenebilir.
  - Gerçek Word ile doğrulandı: belge onarımsız açılıyor, 5 içerik denetimi ve 7 özel özellik okunuyor.

- **6. aşama kararları (uygulama sırasında):**
  - Cevaplar `SupplierSubmission` (hat + firma + sürüm) içinde; içe aktarma birleştirir: ekler korunur, boş yeni not
    eski notu silmez. 7. aşamadaki elle giriş de aynı kaydı kullanacak.
  - Belgedeki `ct.supplierId` / `ct.lineId` seçilen firma/hatla uyuşmazsa içe aktarma durur (firmalar karışmaz).
    Özellik yoksa güncel sürümle ve `[Q-…]` referanslarıyla okunur, kullanıcı uyarılır.
  - Etiket yoksa referanstan sonraki kullanıcı metni alınır; uygulamanın gri ipucu/açıklama satırları ve başlıklar
    alınmaz. Yer tutucu (her iki dilde) boş sayılır.
  - Çözme: Hawa/Ýok/Да/Нет/Yes/No/是/否 (ilk sözcük; kalan not), N/A → «degişli däl»; sayı tek olmalı (fazla metin
    nota); tarih gg.aa.ýýýý, ýýýý-aa-gg, 2026年3月1日; seçenek tam ya da metin içinde tek eşleşme; çok seçimde içerilenler.
  - İnceleme: yeni cevaplar onayla kaydedilir; farklı cevapta eski cevap seçim yapılana kadar korunur; belirsiz
    metin istenirse not olarak saklanır; eksik ve tanınmayan yalnız gösterilir. Vazgeçilirse kopyalanan dosya silinir;
    onaylanırsa Word Kitaphana'ya eklenip cevap kaydına bağlanır.
  - Cevabı olan firma hattan çıkarılamaz, cevabı olan hat silinemez (arşivlenebilir); kilitli projede cevap alınmaz.
  - Gerçek Word ile doğrulandı: Word'de doldurulup kaydedilen form doğru okunuyor.
- **7. aşama kararları (uygulama sırasında):**
  - Elle cevap aynı `SupplierSubmission` kaydına yazılır; varsayılan sürüm: cevap verilen son sürüm, yoksa Word
    gönderilen, yoksa güncel. Birden çok sürüm varsa çiplerle seçilir. Ek sorular da aynı kayıtta cevaplanır.
  - Cevap girişi Soraglar ziyaretiyle ortak bileşen (`AnswerValueInput`); sayı sorusunda birim sorunun birimidir.
  - Kilitli (tamamlanan/arşivdeki) projede cevaplar ve teklifler yalnızca okunur.
  - Teklif (`Quotation`): belge no, tarih, geçerlilik, jemi baha + para birimi, fiyat kalemleri (enjam, daşamak,
    gurnamak, işe girizmek, okatmak, salgyt, başga; her kalemin kendi para birimi olabilir), ödeme, teslim, garanti,
    notlar, Kitaphana belgeleri. Jemi elle yazılmazsa kalemler tek para birimindeyse toplanır; karışık para
    biriminde jemi boş kalır (8. aşamada karşılaştırma para birimi ve elle kur girilecek).
  - Teklifi olan firma hattan çıkarılamaz, teklifi olan hat silinemez; teklif silinince belgeleri Kitaphana'da kalır.
  - Elle cevaba foto/video/belge eklemek 10. aşamada.
- **8. aşama kararları (uygulama sırasında):**
  - Projede karşılaştırma para birimi ve elle kurlar (1 X = kur × ana birim; proje kartından). Ana birim yoksa
    yalnız hepsi aynı para birimindeki fiyatlar karşılaştırılır; kuru olmayan fiyat «Kurs ýok» gösterilir.
  - Karşılaştırmada her firma kendi sürümüyle: cevap verdiği son sürüm, yoksa Word gönderilen, yoksa güncel.
    Soru kimliği kaynak soruya göre sabit olduğundan aynı soru sürümler arasında aynı satırdır; bütün firmalara
    sorulanlar «Umumy», diğerleri ayrı bölümde; sürüme hiç girmemiş soru «Soralmady», cevapsız «Jogap ýok».
    Farklı kütüphane soruları elle eşleştirilmez (istekteki «eşdeğer soru seçimi» şimdilik yok).
  - Sayı satırı yalnız bütün cevaplar aynı birimdeyse sayısal sıralanır; fiyat satırı yalnız karşılaştırma
    para biriminde. Süzgeç: hepsi / farklı olanlar / cevapsız olanlar. Uzun metin hücreye dokununca tam açılır.
  - Ticari bölümde firmanın en yeni teklifi; teklif belgeleri açılabilir. Cevap eklerinde şimdilik yalnız simge.
  - Puanlama: hat başına ölçek 1–5 ya da 1–10 (puan verilince değişmez), ölçüt adı, ağırlık 0–100, yön.
    Ölçüt fiyata ya da sayı sorusuna bağlanabilir; «Ballary teklip et» doğrusal öneri yazar (en iyi = üst,
    en kötü = 1), kullanıcı değiştirebilir; açıklama notu. Ağırlık toplamı 100 değilse ya da puan eksikse
    sonuç «tamamlanmadı»; eksik puanlı firmanın sonucu gösterilmez (0 sayılmaz).
  - Firma hattan çıkarılınca puanları silinmez, yalnız gösterilmez.
- **9. aşama kararları (uygulama sırasında):**
  - `LineDecision`: hat, kazanan firma, tarih, sürüm (firmanın karşılaştırılan sürümü), kazananın puanı, bütün
    adayların o anki sonuçları, en yeni teklif fiyatı, güçlü/zayıf yanlar, gerekçe. Hat başına tek geçerli karar.
  - Seçim → tassyklama penceresi (firma, puan, fiyat, güçlü/zayıf yanlar, diğer firmalar, gerekçe) → kayıt.
    Değerlendirme tamamlanmamışsa uyarılır ama karar yine kullanıcınındır.
  - Yeniden açma gerekçe ister; eski karar silinmez, tarih ve gerekçesiyle «Kararlaryň taryhy»nda kalır.
  - Karar kaydı (geçerli ya da eski) olan hatta firma çıkarılamaz, teklif silinemez, hat silinemez (arşivlenebilir).
  - Kilitli projede ya da arşivdeki hatta karar verilmez/açılmaz.
- **10. aşama kararları (uygulama sırasında):**
  - Ek türlerine `video` eklendi (`AnswerAttachment`: yol, boyut, süre, açıklama). Proje, hat, firma ve teklif
    ekleri `ProcData.media` (kayıt kimliği → ek) içinde; firma cevapları ve ziyaret cevapları kendi eklerinde.
  - Video kamera/galeriden (`image_picker`), `videos/` klasörüne kopyalanır. Dosya adı içerikten (baş ve son 1 MB
    + boyut, SHA-1): aynı video ikinci kez kopyalanmaz. Kopyalama ve okuma parça parça; uygulama donmaz.
    Süre `video_player` ile okunur (10 sn içinde okunamazsa boş kalır, video yine eklenir).
  - Uygulama içi oynatıcı (oynat/durdur, ilerleme); açılamazsa açıklama gösterilir. Açıklama ve silme
    görüntüleyiciden. Kilitli projede/ziyarette yalnız izleme.
  - Video eki kaldırılınca dosya hemen silinmez (aynı dosya başka ekte olabilir). Ayarlar'daki depolama
    kartı video sayısı/boyutunu ve kullanılmayanları gösterir; «Ulanylmaýan wideolary poz» onayla yalnız hiçbir
    ekte geçmeyenleri siler. Bozuk kayıt yedeği varsa (veri tam okunamadı) hiçbir şey silinmez.
  - Firma cevaplarına foto, video ve Kitaphana belgesi eklenir; karşılaştırma hücresinde açılır.
  - Sıkıştırma yok (önceden kararlaştırıldı).

- **11. aşama kararları (uygulama sırasında):**
  - Word, Excel ve PowerPoint paket eklemeden elle OOXML ile yazılır (`lib/services/office/`): ortak yardımcı, üç yazıcı
    ve rapor içeriğini kuran birleştirici. Metinler arayüz dilinde `ReportText` ile gelir; servis metin üretmez.
  - Word: (A) hattın üpjünçisiz nusgası — `ct.kind=template`, `ct.supplierId` ve `ct.issueId` yok, gönderim kaydı
    tutulmaz; doldurulup gelirse herhangi bir adaya mevcut içe aktarıcıyla alınır (sürüm `ct.version`). (B) mevcut
    firmaya özel form. (C) cevap raporu: sorular, cevaplar, notlar, ek sayıları ve belge adları, ek sorular, kaynak
    belgeler. (D) teklif raporu. (E) karar belgesi: kazanan, puan, fiyat, gerekçe, sıralama (karar anındaki puanlar),
    ölçütler ve puanlar, yeniden açılmış kararların geçmişi; karar yoksa bu açıkça yazılır.
  - Excel: «Umumy syn» sayfası + hat başına sayfa. Sayılar sayı hücresi (san soruları, puanlar, toplam, sıra,
    karşılaştırma para birimindeki fiyat, cevapsız soru sayısı); cevapsız «Jogap ýok», sorulmamış «Soralmady».
  - PowerPoint: kapak, proje özeti, hat başına 8 bölüm (özet, adaylar, teknik, fiyat, kapasite/sayısal, teslim ve
    garanti, yöntem, sıralama), seçilen firmalar, son karar ve öneriler. Proje geneli ya da tek hat. Tablolar en çok 4
    firma sütunu ve 10 satırla bölünür. Yalnız gerçek veri; eksik değer «—», karar yoksa «Ýeňiji saýlanmady».
  - Bütün raporlar Kitaphana'ya eklenir; açma ve telefona kaydetme mevcut diyalogla.
  - Arayüz: proje ve hat ekranında «Hasabatlar» kartı; cevap ekranında ve kayıtlı teklifte Word düğmesi.
  - Doğrulama: üretilen dosyalar gerçek Word, Excel ve PowerPoint'te (COM) açıldı; slaytlar görsel olarak kontrol edildi.

- **12. aşama kararları (uygulama sırasında):**
  - Paketler: `qr_flutter` (QR gösterme), `mobile_scanner` (kamera ile okuma; kamera izni paketin kendisinde).
  - Katmanlar: `services/transfer/transfer_core.dart` (platformdan bağımsız kurallar, arayüzler),
    `transfer_io.dart` (gönderen HTTP sunucusu, alan istemci, güvenli değiştirme, kurtarma),
    `transfer_engine_io.dart` / `_stub.dart` (telefon / web; web'de özellik gizli), `state/transfer_controller.dart`
    (`AppController.transfer`), `ui/settings/transfer_screen.dart`. Giriş: Sazlamalar → «Doly geçirmek».
  - QR: `ctx1:` + base64 JSON — adresler (telefonun bütün IPv4 adresleri; Wi-Fi ve hotspot), port, 256 bit tek
    kullanımlık anahtar, uygulama sürümü, veri şeması. Veri ya da API anahtarı yok.
  - Kimlik: alan taraf anahtarla istek yapar (yanlış anahtar 401); gönderen rastgele nonce'a HMAC-SHA256 kanıtı
    döndürür (alan taraf gönderenin QR'daki anahtarı bildiğini doğrular). Oturum onaydan sonra, iptalde ya da
    30 dakikada kapanır; anahtar geçersiz olur. Not: yerel ağda trafik şifresiz HTTP'dir (anahtar korumalı).
  - Aktarılan: `places_v3`, `plan_v3`, `attachments_v1`, `trip_v1`, `library_v1`, `qa_v1`, `proc_v1`, bozuk kayıt
    yedekleri, dil, harita katmanı, Kitaphana görünümü/sıralaması + `files/`, `photos/`, `videos/`, `thumbs/`.
    Aktarılmayan: güncelleme bayrakları, yol önbelleği, konum izni açıklaması bayrağı, harita önbelleği.
    Yollar `@app/…` olarak göreli gider, alan taraf kendi klasörüne çevirir.
  - Sürüm: veri şeması (`transferSchema`) iki telefonda eşit olmalı; değilse hiçbir şey değişmez ve eski olan
    telefonun güncellenmesi söylenir. Uygulama sürümü önizlemede gösterilir.
  - Alan taraf: QR okununca hiçbir şey silinmez → önizleme (şimdiki / yeni sayılar ve boyut) + kırmızı uyarı +
    açık onay → `.transfer_in/` klasörüne indirme (yarım dosya `.part`, HTTP Range ile kaldığı yerden; takılan
    bağlantı 30 sn) → her dosya SHA-256 → kayıtlar okunur mu → eski ayarlar ve klasörler `.transfer_backup/`
    altına (klasör yeniden adlandırma) → yeni veri yerine → doğrulama → onay → yedek silinir → gönderene «tamam».
    Hata: eski veri geri gelir, yeni veri sonraki deneme için `.transfer_in/`'e döner, «Täzeden synanyş».
    Değiştirme sırasında uygulama kapanırsa açılışta (`main`) eski veri geri yüklenir.
  - Boş alan: Android `StatFs` (MainActivity'de küçük kanal); bilinmiyorsa denetim atlanır.
  - Değiştirme sırasında ekrandan çıkılmaz; gönderen yalnız alan tarafın doğrulanmış onayından sonra
    «tamamlandı» gösterir.

## Yeni paketler (indirme gerekir; her biri ilgili aşamada ayrıca onaylanır)
- `video_player` (10. aşama) — resmi Flutter paketi, uygulama içi video.
- `qr_flutter` ve `mobile_scanner` (12. aşama) — QR üretme ve kamera ile okuma.
- Doğrudan bağımlılık olarak eklenecek ama zaten projede olanlar (indirme yok): `archive`, `xml`, `crypto`.

## Aşamalar (her biri ayrı commit, sonunda rapor)
1. İnceleme ve mimari (bu belge), CLAUDE.md güncellemesi.
2. Şirket profili ve projeler (model, `proc_v1`, denetleyici, sekme, proje listesi/ayrıntı/durumlar).
3. Hatlar ve tedarikçiler (merkezi kayıt, hat ataması, «bir firma bir hat» kuralı, arşiv/güvenli silme).
4. Soru formu: kategori/soru seçimi, sıralama, sürümleme, yayımlama, ek soru; `unit` alanı.
5. Firmaya özel Word soru formu üretimi.
6. Word cevabını okuma ve inceleme ekranı.
7. Elle cevap toplama ve teklifler.
8. Karşılaştırma paneli ve ağırlıklı puanlama.
9. Hat başına tek kazanan kararı (onay, yeniden açma kaydı).
10. Fotoğraf ve video (oynatıcı, boyut/süre, depolama).
11. Word, Excel, PowerPoint raporları.
12. QR ile tam aktarım ve güvenli değiştirme.
13. Genel test, README, release APK.
