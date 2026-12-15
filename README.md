# China Travel (Android APK)

Çin'e iş gezisi için yol planlayıcı. 1–3 kişi kullanır; sunucu ve hesap yok.

Gidilecek 10–15 yeri (fabrika, pazar, market…) listeye eklersiniz. **Rotany hasapla**
butonuna basınca uygulama:
- telefonun konumundan başlayarak en kısa sırayı bulur,
- gerekirse günlere böler,
- her durağın nedenini yazar («Size iň ýakyn · 4,1 km · 12 min»),
- rotayı Google haritasında çizer.

**Git** butonu Google Maps uygulamasını yol tarifiyle açar.

- Arayüz dili **Türkmence** (varsayılan) ve **Rusça**; Ayarlar'dan değişir. Arayüzde
  Türkçe metin yok.
- Tasarım: `docs/superpowers/specs/2026-12-09-china-travel-google-design.md`
- Plan: `docs/superpowers/plans/2026-12-09-china-travel-google.md`
- Görsel örnek: `Design-png/image.png`

## Anahtarsız mod (şu anki kullanım, 2026-12-09)
Kullanıcı Google Cloud'a kart vermemeyi seçti (B seçeneği). Anahtar yokken:
- **Harita:** OpenStreetMap (`flutter_map`, `ui/map/osm_map_view.dart`).
  OSM WGS-84 olduğu için GCJ-02 noktalar çizimden önce çevrilir.
- **Sıralama ve yol:** `ORS_API_KEY` varsa OpenRouteService ile gerçek yol süresi, mesafesi ve
  çizgisi (`services/ors_client.dart`; OSM verisi, WGS-84 ↔ GCJ-02 çevrilir). O da yoksa kuş uçuşu
  tahmin, çizgiler kesikli. Öncelik: Google → ORS → tahmin (`services/route_client.dart`).
- **Yer ekleme:** Google Maps linki ya da koordinatla. Arama kapalıdır.
- **«Google Maps-da aç»:** Günün durakları sırayla Google Maps uygulamasına gider
  (`services/nav_links.dart`, en fazla 9 ara durak, fazlası parçalara bölünür).
- **VPN bandı:** «Google Maps için VPN» der. OSM haritası VPN'siz de açılır.

`keys.json`'a anahtar girilirse kod değişmeden Google haritası, arama ve gerçek süreler gelir.

Ortak kurallar:
- Plan tek liste olarak dikey çizelgede gösterilir (Siziň ýeriňiz → 1 → 2 …, aralarda yol
  bilgisi; `ui/home/plan_timeline.dart`). Saat ve gün yok.
- Ayarlar'da yalnızca dil ve «Synag ýerlerini goş» (6 şehirden deneme yerleri,
  `services/sample_places.dart`) var. Plan ayarları sabit: araba, tek liste.
- Harita yalnızca Çin: merkez Çin sınırları içinde kalır, en fazla 3. seviyeye uzaklaşır; açılışta Çin'in tamamı sığdırılır.
- Konum Çin dışındaysa kullanılmaz (Çin içindeyse mesafe ne olursa olsun kullanılır); sıralama listenin ilk yerinden
  başlar ve `farFromStart` uyarısı çıkar.
- Konum izni 30 sn içinde gelmezse konumsuz devam edilir.

## 1. Durum (2026-12-09)
- Google haritalı tek liste sürümü yazıldı.
  - `flutter analyze` temiz, tüm testler geçiyor.
  - Release APK ve web sürümü derleniyor.
- Chrome'da anahtarsız mod denendi: OSM haritası, yer ekleme, rota, Google Maps butonu.
- Gerçek Google anahtarıyla henüz denenmedi: harita, arama, gerçek süreler, uydu kayması
  düzeltmesi.

## 2. Teknik kararlar
- **Harita:** `google_maps_flutter`. Android ve web'de aynı kod. İki görünüm var:
  Normal ve Hemra (uydu, `MapType.hybrid`).
- **Arama:** Google Places API (New) `places:searchText`, `regionCode: CN`.
- **Süreler ve çizgiler:** Google Routes API.
  - `computeRouteMatrix`: tüm çiftlerin süresi.
  - `computeRoutes`: her bacağın çizgisi.
  - Google Çin'de toplu taşıma süresi vermez; yalnızca araba ve yürüyüş var.
  - Ağ ya da kota hatasında kuş uçuşu tahmin kullanılır (`estimator.dart`) ve uyarı gösterilir.
- **Koordinatlar:** Uygulama içi her şey **GCJ-02**.
  - Google'ın Çin yol haritası ve Places GCJ-02 kullanır.
  - Uydu görüntüsü WGS-84'tür. Uydu açıkken noktalar `ui/map/map_points.dart` ile
    çevrilip çizilir.
  - GPS konumu (WGS-84) girişte GCJ-02'ye çevrilir (`services/location_service.dart`).
  - Aynı sebeple telefonun mavi konum noktası kapalıdır; yerine plan başlangıcı işareti çizilir.
- **Sıralama:** `RouteOptimizer` (Held–Karp ≤ 15 yer, üstü sezgisel; dönüşsüz) ve
  `DayPlanner` (günlük saat sınırı).
  - Düğüm 0 başlangıçtır. Konum yoksa sanal düğüm, listenin ilk yerini başa zorlar.
- **Neden kodları:** `StopReason` (`nearestToYou`, `firstInList`, `nearestNext`, `next`).
  Metinler `ui/labels.dart` içinde.
- **Durum yönetimi:** `provider` ve tek `AppController`. Ekranlar servislere doğrudan
  dokunmaz. Kitaphana `LibraryController` içinde; yerleri bilmez, ekranlar ona
  `AppController.library` üzerinden ulaşır.
- **Veri:** `shared_preferences` JSON.
  - Anahtarlar: `places_v3`, `plan_v3`, `settings_v3`, `locale`, `map_layer`, `leg_cache_v3`,
    `library_v1`, `library_view`, `library_sort`, `trip_v1`, `location_explained`.
  - `attachments_v1` artık yazılmaz; ilk açılışta bir kez `library_v1`'e taşınır.
- **Harita görünümü** (tasarım: `docs/superpowers/specs/2026-12-11-premium-map-design.md`):
  - Veri: `assets/geo/china.json` (sınır + eyaletler) ve `assets/geo/cities.json` (64 büyük şehir),
    ikisi de Natural Earth, kamu malı; kaynak ve yeniden üretme `assets/geo/README.md`. Veri WGS-84;
    Google yol haritasında GCJ-02'ye çevrilir.
  - Dış sınır lacivert + beyaz hale (ülke görünümünde kesikli, yakında düz), eyaletler ince mavi-gri;
    yol yazıları göründüğünde (zoom ≥ 9) sadeleştirilmiş eyalet çizgileri gizlenir. Çin dışı soluk.
  - Yazılar (kullanıcı kararı A): Google'ın idari, su ve arazi yazıları stil ile gizli
    (`ui/map/map_style.dart`); zoom ≥ 9'da yalnız yol ve mekân yazıları gelir (Çince olabilir).
    Eyalet ve şehir adları uygulamanın İngilizce katmanı (`pickMapLabels`, üç seviye: ülke / eyalet /
    şehir, çakışanlar gizli). OSM'nin yazıları görüntüye gömülü, gizlenemez.
  - Eyalete dokununca açık mavi dolgu ve altta panel: İngilizce ad, o eyaletteki kayıtlı yer sayısı
    (`placesInProvince`), yer listesi.
  - Animasyonlar (`ui/map/map_anim.dart`): sınır uygulama açıkken bir kez çizilir, rota değişince
    çizilir (beyaz alt çizgiyle), adlar ve işaretler yumuşak belirir, konum bulununca 3 nabız.
    Telefonda «animasyonları azalt» açıksa hepsi atlanır. Google'da çizgiler 24 adımda güncellenir.
  - Web: haritanın üstündeki kutular `pointer_interceptor` ile sarılı (tıklama haritaya geçmesin).
- **Syýahatyň başlangyjy:** kalkış sabit (Aşgabat). Açılıştan sonra bir kez (ve Ayarlar'dan)
  varış havalimanı (`services/airports.dart`, ~34 havalimanı, yaklaşık WGS-84 → GCJ-02; ya da
  koordinatla) ve ilk hedef seçilir (`TripSettings`, `trip_v1`).
  - Rota: konum yoksa ya da Çin dışındaysa havalimanından başlar (`PlanWarning.startAirport`);
    gidilmemiş ilk hedef zorunlu ilk durak (`StopReason.firstDestination`).
  - Ana ekranda varış kartı: havalimanı → ilk hedef (anahtarsız ≈ tahmin), «Kartada görkez»,
    Google Maps yol tarifi. İlk rota hesabından önce bir kez konum açıklaması gösterilir.
  - Gömülü listede olmayan havalimanı: anahtar varsa kurulumda «Google-da gözle»
    (`searchAirportsOnline`, sorguya gerekirse «airport» eklenir).
  - «Başlangyjy üýtget» (plan altında): telefonun konumu, haritadan nokta ya da listeden yer.
    Elle başlangıç `trip_v1` içinde saklanır; varken konum istenmez, her hesapta o kullanılır.
- **Harita:** işarete dokununca üstte kısa bilgi kartı (sıra, neden, yol; «Giňişleýin» detayı
  açar, «Git» yol tarifi). Başlangıç mavi, rotanın son durağı yeşil.
  - Üstte yarı saydam çubuk: başlık, Adaty/Sputnik (ru Карта/Спутник), ayarlar ve internetsiz arama
    (kayıtlı yer, eyalet, şehir; `services/map_search.dart`). Altında kategori filtresi: seçilmeyen
    kategorilerin işaretleri soluklaşır.
  - Sağda dikey kontroller: pusula (harita döndürülünce), «Bütin ugry görkez» (`fitRequest`),
    «Bütin Hytaý» (`resetRequest`), «Meniň ýerim» (`locateMe`, mavi nokta).
  - Kapalı alt panel: kalan ve gezilen yer sayısı; açık panelde rota toplam mesafe ve süre.
  - Yer ikonu: sitesi olan yer haritada ve listelerde sitenin kendi ikonuyla görünür
    (`services/favicon_service.dart`: sayfadaki `<link rel=icon>`, `/favicon.ico`, en son Google ikon servisi).
    İkon bir kez indirilip `files/` içine yazılır (`Place.iconPath`, `iconSite`), QR aktarımıyla taşınır; site
    değişince yenilenir. İkonu yoksa kategori ikonu; yeni yerlerin varsayılan kategorisi «Ýer» (konum ikonu),
    Fabrik vb. elle seçilir. Rota numaralı işaretlerde numara kalır. Tasarım:
    `docs/superpowers/specs/2026-12-12-place-icons-design.md`.
- **Kitaphana (belgeler):** alttaki sekme (Karta | Kitaphana). Tasarım:
  `docs/superpowers/specs/2026-12-11-document-library-design.md`.
  - PDF, DOCX, XLSX, PPTX. `file_picker` ile (çoklu) seçilir, `<appDocs>/files/` içine kopyalanır.
    `office_viewer` ile internetsiz, uygulama içinde gösterilir (yalnızca okuma).
  - Model `models/library.dart`: `LibraryDoc`, `DocCategory` (8 hazır + özel), `DocLink`
    (belge ↔ yer, çoka-çok; dosya kopyalanmaz). Arama/süzgeç/sıra `services/library_search.dart`.
  - Yer detayında «Resminama goş» (kütüphaneye ekler ve bağlar) ve «Kitaphanadan saýla».
    Yer ekranında belge silinmez, yalnız bağlantı kalkar. Yer silinince bağlantılar gider, belge kalır.
  - Kapak: PDF/PPTX/DOCX ilk sayfası `<appDocs>/thumbs/<id>.png` (bir kez; olmazsa `''`, ikon).
  - Okumaya devam: PDF sayfası ve PPTX slaytı `lastPosition` olarak saklanır.
  - Ayarlar'da depolama bilgisi (sayı, boyut, türler, bulunamayan dosyalar; otomatik silme yok).
  - Web önizlemesinde PDF açılmıyor (office_viewer'ın web derlemesindeki hata; Dart katmanı
    masaüstü/telefonda aynı dosyayı okuyor). Web'de kapak üretilmez.
- **Soraglar (iş ziyareti soru-cevap):** üçüncü alt sekme. Tasarım:
  `docs/superpowers/specs/2026-12-11-business-qa-design.md`.
  - Sorular her zaman kullanıcının yazdığı / seçtiği sorulardır; kategoriye göre soru üretilmez.
  - Model `models/qa.dart`, mantık `state/qa_controller.dart` (`AppController.qa`), kayıt `qa_v1`
    (bozuksa `qa_v1_corrupt` yedeği). Ziyaret açılırken sorular kopyalanır (eski ziyaret değişmez).
  - Kayıt toplu yapılır: bir yazma sürerken gelen değişiklikler bir sonraki tek yazmaya katılır.
  - Ekranlar `ui/qa/`: soru kütüphanesi (arama, grup/etiket süzgeci, sürükleyip sıralama),
    soru düzenleyici (7 cevap türü), grup yönetimi.
  - Yer detayındaki «Soraglar» kartı → `ui/qa/location_qa_screen.dart`: kitaphanadan seçme, sıralama,
    yerden kaldırma, yalnız bu yere ait soru, «Diňe şu ýer üçin üýtget» (kopya), duşuşyk başlat /
    meýilleşdir, duşuşyk listesi.
  - Duşuşyk ekranı `ui/qa/visit_screen.dart`: tek soru gösterir (yalnız o kart çizilir; yüzlerce soruda
    telefon kasmasın), «Yzyna» / «Indiki»; üstte «3 / 34», ilerleme, ✓/✗ sayısı; ☰ sol panel: özet rozetleri ve
    «Jogapsyz» / «Jogaply» tembel listeleri (dokununca o soruya). Genel bellik ve «Duşuşygy tamamla» son soruda.
    Tasarım: `docs/superpowers/specs/2026-12-12-visit-stepper-design.md`. Durum menüsü, her türün cevap
    alanı, Degişli däl, bellik, «Täzeden gerek» (möhlet, bellik, ýerine ýetirildi). Metin alanları
    400 ms duraklamadan sonra kaydedilir (ekran kapanırken bekleyen kayıt yazılır); «Ýatda saklandy».
  - Cevap ekleri: fotoğraf (kamera/galeri, `PhotoService`, büyütüp silme) ve Kitaphana belgesi (yalnız
    id; yeni belge önce `library.importDocs`). Kaldırmak yalnız bağlantıyı siler; Kitaphana'dan silinmiş
    belge «Resminama tapylmady» olarak görünür.
  - «Resminamadan sorag al» (`ui/qa/question_import_screen.dart`, okuyucu `services/office/pptx_questions.dart`):
    PPTX'teki «Sorag»/«Вопрос» sütunlu tablolardan sorular okunur; önizlemede seçilir, metni düzeltilir, grup
    (sunum adı) ve cevap türü seçilir. Slayt başlığı etiket olur; kütüphanede olan soru seçilmemiş gelir.
    Tasarım: `docs/superpowers/specs/2026-12-12-pptx-questions-design.md`.
  - Kabul ölçütleri: «№ | Nämä seretmeli | ✗ Kabul edip bilmeýäris | ✓ Kabul edýäris» tabloları da okunur
    (`QuestionTemplate.reject/accept`, görüşmede kopyası). Görüşmede tablo satırı gibi kırmızı ✗ / yeşil ✓ hücreleri;
    dokunulan hücre `QuestionAnswer.verdict` olur (cevaptan ayrı, cevaplanmış sayılır), özette ✓/✗ sayısı.
    Düzenleyicide iki isteğe bağlı alan. Satyn alyş puanlamasına ve raporlara taşınmaz.
  - Soru seçme (`ui/qa/question_picker.dart`, Soraglar ve Satyn alyş'ın tek seçicisi): açılır-kapanır gruplar
    (birden çok grupta kapalı başlar, «hemmesini aç / ýap»), grup başında «hepsini seç» ve seçilen/toplam,
    harf farkını önemsemeyen canlı arama (`fold`: O=Ö, S=Ş, Е=Ё…; aramada eşleşen gruplar açık),
    zaten eklenenler işaretli ve seçilemez.
  - «Täze duşuşyk» (Duşuşyklar bölümü): yer seçmeden sorular ve ad seçilir (`QaController.startFreeVisit`,
    `locationId` boş); listede ve ekranda yer adı yerine görüşmenin adı.
    Tasarım: `docs/superpowers/specs/2026-12-12-question-criteria-design.md`.
  - Soraglar sekmesinde üç bölüm (`ui/qa/qa_overview.dart`): Soraglar (kütüphane) | Duşuşyklar (bütün
    ziyaretler + genel arama; sonuç ziyareti açıp soruyu vurgular) | Garaşylýanlar (möhlete göre).
  - Duşuşyk özeti (jogaply, degişli däl, jogapsyz, täzeden gerek, ekler) ve iki duşuşyğu karşılaştırma
    (`compare_screen.dart`, kaynak soru id ile eşleşir, farklar işaretli). Seçimde önce aynı yer, sonra
    başka yerler (yer adıyla); başka yerle karşılaştırınca başlıkta iki yerin adı görünür.
  - Tamamlandy / Ýatyryldy duşuşyk kilitlidir (`QaController.isLocked`): cevap, Degişli däl, bellik ve
    ekler değişmez; «Täzeden gerek» alanları açık kalır. «Täzeden aç» durumu Dowam edýär yapar.
  - Arhiw (`ui/qa/archive_screen.dart`): silinen kütüphane soruları; «Dikelt» eski sırasına döndürür,
    eski yer atamaları geri gelmez.
- **Satyn alyş (satın alma / tedarikçi değerlendirme):** dördüncü alt sekme. İstek:
  `docs/superpowers/specs/2026-12-11-procurement-request.md`; tasarım ve aşama kararları:
  `…-procurement-design.md`; kabul listesi: `…-procurement-acceptance.md`.
  - Model `models/procurement.dart`, mantık `state/procurement_controller.dart` (`AppController.procurement`),
    kayıt `proc_v1` (bozuksa `proc_v1_corrupt`). Taslama → liniýa (hat) → üpjünçiler; bir firma aynı
    taslamada yalnız bir hatta, başka taslamada serbest; firma kaydı tek (kopya yok).
  - Soru formu Soraglar'ın grup ve sorularından seçilir (otomatik soru yok). Yayımlanan sürüm donar;
    bir hattın bütün firmaları aynı sürümü alır, sonraki değişiklik yeni sürüm açar.
  - Word: firmaya özel soru formu (`services/docx/questionnaire_docx.dart`, sabit `[Q-…]` kimlikleri ve
    içerik denetimleri), doldurulmuş Word'den cevap alma (`answer_reader.dart` + `answer_import.dart`):
    önizleme, eski/yeni seçimi, onaysız hiçbir şey yazılmaz, asıl belge Kitaphana'da saklanır.
  - Teklifler (kendi para birimiyle), karşılaştırma (`services/comparison.dart`; eksik cevap ayrı, farklı
    birim/para birimi sessizce eşitlenmez, elle kurlar), ağırlıklı puanlama, hat başına tek kazanan
    kararı (yeniden açma gerekçeli, geçmiş korunur).
  - Foto, video (uygulama içinde oynatma, içerik özetiyle tek kopya) ve belge ekleri.
  - Hasabatlar (`services/office/`, paketsiz OOXML): Word (şablon, cevaplar, teklif, karar), Excel
    karşılaştırma, PowerPoint sunum; hepsi Kitaphana'ya eklenir.
  - Liniýa duşuşygy (tasarım `docs/superpowers/specs/2026-12-15-line-visit-design.md`): liniýa ekranında
    «Duşuşyk» → firma seçilir → Soraglar'ın duşuşyk ekranı (tek soru, ✗/✓, sol panel). Duşuşyk her zaman
    onaylı sürümle başlar (yalnız taslak varsa «Tassykla we başla»); sorular = sürüm + firmanın goşmaça
    soragları, ✗/✓ kütüphaneden. Duşuşyk `qa_v1`'de, `Visit.proc` (lineId, supplierId, versionNo) ve
    `VisitQuestion.formQuestionId` yalnız kimlik (`AppController.startLineVisit`).
  - Duşuşyk cevaplarını firmanın soru formuna geçirme: «Tamamla» sonrası ya da «Soragnama geçir»;
    Word içe aktarımının inceleme ekranı (`visitAnswerImport`, dosyasız): farklı cevapta eski korunur,
    kullanıcı seçer. Değer, Degişli däl, not ve ✓/✗ geçer; fotoğraflar duşuşykta kalır. Kilitli projede
    ya da firma liniýadan çıkarıldıysa geçmez.
- **Silme onayı ve liste menüleri:** silme/kaldırma hep `ui/confirm_remove.dart` (`confirmRemove`): arka
  plan bulanık, adı, «Hakykatdan aýyrmak isleýärsiňizmi?», «Ýok / Hawa». Liste satırlarında ✕ yerine «…»
  (`RemoveMenu`); soru formu satırında «✱ Hökmany» ve «✕ Aýyr».
- **Kaydırma çubuğu:** bütün dikey listelerde tutup sürüklenebilir (`ui/scroll_behavior.dart`). Alt sekmeler
  `IndexedStack`'te açık durduğu için her sekme `PrimaryScrollController.none` ile kendi denetleyicisini kullanır.
- **QR ile tam aktarım (Sazlamalar → «Doly geçirmek»):** iki telefon arası tek yönlü klon, internet
  gerekmez (aynı Wi-Fi / hotspot). `services/transfer/`, `state/transfer_controller.dart`,
  `ui/settings/transfer_screen.dart`.
  - Gönderen yerel HTTP sunucusu açar; QR'da yalnız oturum bilgisi (adresler, port, tek seferlik
    anahtar, sürüm, şema). İki taraf HMAC ile doğrulanır; kod 30 dakika geçerli.
  - Bütün kullanıcı kayıtları ve `files/`, `photos/`, `videos/`, `thumbs/` dosyaları; yollar
    taşınabilir biçimde çevrilir. Alan telefon özet gösterir ve açık onay ister, yer kontrolü yapar.
  - Dosyalar `.transfer_in/` içine parça parça (Range, kesilirse devam), SHA-256 denetimi. Eski veri
    `.transfer_backup/`'a alınır; değiştirme ve doğrulama bitmeden silinmez. Hata ya da uygulama
    kapanması durumunda açılışta eski veri geri yüklenir (`main.dart` → `transfer.recover()`).
  - Boş yer Android'de `MainActivity.kt` (`china_travel/storage`, StatFs) ile okunur.
  - QR'a yalnız Wi-Fi / hotspot adresleri yazılır (`pickHosts`: VPN `tun…` ve mobil veri `rmnet…/ccmni…`
    çıkar); alan telefon bütün adresleri aynı anda dener. Bağlanamazsa denenen adresler, nedenleri ve
    «VPN'i kapat, aynı Wi-Fi ya da hotspot» ipucu gösterilir. Bluetooth desteklenmez.
    2026-12-15: gerçek iki telefonda Wi-Fi ve hotspot denemesi başarısız oldu; neden henüz kesin değil
    (VPN / Wi-Fi'de cihaz yalıtımı / internetsiz hotspot şüpheli), 1.6.0'daki ayrıntılı hata ile bakılacak.
- **Şehir sıralı, tarihli rota** (`TripSettings.stages`, `startDate`/`endDate`; tasarım
  `docs/superpowers/specs/2026-12-12-city-route-design.md`): her yer en yakın şehre düşer, şehirler verilen
  sırayla, her şehir yeni günde; 300 km'den uzun geçiş uçuş (`Leg.flight`, ≈3 sa + 700 km/sa). Gün ayarı yoksa
  günde 8 saat. Çizelgede şehir başlığı ve tarih. Gezi ayarında tarih ve şehir listesi.
  - Sazlamalar → «Zawod saparyny goş»: `assets/preset/trip.json` (git dışı, WGS-84) varsa görünür.
- **Faýllara ýükle:** Kitaphana belgesinin sayfasında tek dosya, Kitaphana başlığında hepsi tek ZIP
  (`AppController.downloadDocument` / `downloadLibraryZip`, sistemin «farklı kaydet» penceresi).
- **Bağlantı kontrolü:** Android'de `https://www.google.com/generate_204` (5 sn). Google'a
  ulaşılamazsa haritanın üstünde VPN uyarısı çıkar.
- **Android:** Google Play Hizmetleri gerekir (Huawei vb. desteklenmez).

## 3. Dosya yapısı
```
lib/
  main.dart                     web'de Maps JS betiğini yükler, controller'ı başlatır
  platform/web_maps_loader*.dart
  models/  place, category, leg, plan (PlanSettings, RoutePlan, DayPlan, PlannedStop,
           StopReason), plan_codes, travel_mode, map_layer, attachment (eski kayıt), library, trip,
           qa (soru, grup, yer sorusu, ziyaret, cevap, ek), procurement
  services/ google_client, route_planner, route_optimizer, day_planner, estimator,
            leg_cache, location_service, location_parser, link_resolver, geo, polyline,
            storage, file_service (+ file_store_io/stub), china_regions, airports,
            library_search, thumbnailer (+ thumb_render_io/stub), photo_service, video_service
            (+ video_store/source io/stub), comparison, answer_import, export_service,
            update_service, update_installer
    docx/ questionnaire_docx, answer_reader
    office/ ooxml, docx_report, xlsx_writer, pptx_writer, procurement_reports
    transfer/ transfer_core, transfer_io, transfer_engine (+ _io/_stub)
  state/app_controller.dart, library_controller.dart, qa_controller.dart,
        procurement_controller.dart, transfer_controller.dart
  ui/ app, main_shell (alt sekmeler), theme, labels
      map/ google_map_view, map_points
      home/ home_screen, stop_row
      panels/ add_place_sheet, place_detail_sheet
      files/ document_viewer, attachment_tile (DocTile), doc_badge, file_format
      library/ library_screen, doc_detail_screen, category_manager_screen, doc_cover
      qa/ qa_screen (bölümler), qa_overview, question_editor_screen, group_manager_screen,
          location_qa_screen, visit_screen, visit_row, compare_screen, qa_widgets
      proc/ proc_screen, project_*, line_*, suppliers_*, questionnaire_screen, answers_screen,
            answer_review_screen, quotes_screen, compare_screen, currency_screen, evaluation_screen,
            decision_screen, company_screen, reports_ui
      settings/ settings_screen, transfer_screen
      setup/ trip_setup_screen
  l10n/ app_ru.arb (şablon), app_tk.arb
```
ARB'ler doğrudan düzenlenir, ardından `flutter gen-l10n` çalıştırılır.

## 4. Kurulum ve komutlar
```
flutter pub get
flutter test
flutter analyze
flutter run -d chrome --dart-define-from-file=keys.json        # Chrome'da önizleme
flutter build apk --release --dart-define-from-file=keys.json
```
`keys.json` yoksa `keys.example.json`'u kopyalayın. Anahtar boşsa uygulama yine açılır:
- haritanın yerinde bilgi kartı görünür,
- arama kapalıdır,
- süreler tahminidir.

## 5. Google anahtarı
Tek anahtar dört API için kullanılır.

1. https://console.cloud.google.com → yeni proje açın.
2. **Faturalandırma** hesabı ekleyin. Kart istenir, ama aşağıdaki kotalar ücretsizdir:
   - Android haritası sınırsız,
   - diğer API'lerde aylık ücretsiz kullanım bu uygulama için fazlasıyla yeter.
3. **API'ler ve Hizmetler → Kitaplık** bölümünden şunları etkinleştirin:
   - Maps SDK for Android
   - Maps JavaScript API (Chrome önizlemesi için)
   - Places API (New)
   - Routes API
4. **Kimlik bilgileri → API anahtarı oluştur.**
5. Proje kökünde `keys.json` oluşturun: `{"MAPS_API_KEY": "anahtar"}`. Bu dosya git'e girmez.
   - Gradle bu dosyayı okuyup anahtarı manifest'e koyar.
   - Dart tarafı anahtarı `--dart-define-from-file` ile alır.
6. İsteğe bağlı: anahtarı kısıtlayın. Örnek: Android paket adı
   `com.travelplanner.travel_planner` + SHA-1, web için `http://localhost:*`.

### OpenRouteService anahtarı (kartsız)
1. https://openrouteservice.org → ücretsiz kayıt → Dashboard → token oluşturun (kart istenmez;
   günde ~2000 rota, ~500 matris).
2. `keys.json` içine ekleyin: `{"MAPS_API_KEY": "...", "ORS_API_KEY": "..."}`.
3. Çin'de OSM yol verisi büyük yollarda iyi, ara sokaklarda Google kadar tam değil.

## Yeni sürüm yayınlama (uygulama içi güncelleme)
Uygulama Ayarlar'daki «Täzelenmäni barla» ile açık depo
`Seyidow71739597/china-travel-releases`'teki son sürümü okur (token yok). Kod o depoda değil.

1. `pubspec.yaml` içinde `version`'ı artır (ör. `1.0.1+2`; `+` sonrası her sürümde büyümeli).
2. `flutter build apk --release --dart-define-from-file=keys.json`
3. Yayınla (etiket `v` + sürüm, dosya adı `.apk` ile bitmeli):
   ```
   gh release create v1.0.1 build/app/outputs/flutter-apk/app-release.apk -R Seyidow71739597/china-travel-releases -t "1.0.1" -F notlar.md
   ```
   `gh` burada: `C:\Users\User\tools\gh\bin\gh.exe`. GitHub'a VPN proxy'si üzerinden çıkılıyor:
   önce `$env:HTTPS_PROXY="http://127.0.0.1:10809"`.
   `notlar.md` biçimi: `## tk` altında Türkmence, `## ru` altında Rusça maddeler.

**İmza anahtarı:** `android/app/upload-keystore.jks` + `android/key.properties` (ikisi de git dışında).
Kaybolursa telefonlar yeni sürümü güncelleme olarak kabul etmez (silip yeniden kurmak gerekir):
ikisini de güvenli bir yere yedekle.

## 6. Sıradaki işler
- Satyn alyş release APK'sı internet/VPN açıkken derlenmeli (Gradle proxy 127.0.0.1:10809); QR
  aktarımı ve video iki gerçek telefonda denenmeli.
- Gerçek anahtarla cihazda deneme: harita, arama, rota çizgileri, uydu kayması, VPN uyarısı.
- Uygulama ikonu hâlâ Flutter'ın varsayılanı.
