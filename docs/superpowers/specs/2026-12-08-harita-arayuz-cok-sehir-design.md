# Tasarım: Harita merkezli arayüz + çok şehirli gezi
> **Eski belge.** Yerini `2026-12-09-china-travel-google-design.md` aldı.

Tarih: 2026-12-08 · Durum: kullanıcı onayı bekliyor · Kontrolcü okudu, sorular belgeye işlendi

## 1. Amaç ve neden

Kullanıcı ve 1–3 yol arkadaşı Çin'de birden fazla şehri gezecek. Kaç gün kalacakları belli değil.
Uygulamanın yapması gerekenler:
- Her şehirde gezilecek yerleri en kısa sırayla günlere bölmek, saatleri göstermek ve rotayı haritada çizmek.
- Şehirler arası yolculukta en iyi ulaşım yolunu (tren/uçak/araba), süreleri ve bilet sitelerini göstermek.

Her şey **harita üzerinde** olacak, ayrı liste ekranlarıyla değil.

Mevcut model, servis ve controller katmanı derleniyor ve testleri geçiyor
(bkz. README). Bu belge iki şeyi kapsıyor:
- arayüzü,
- tek şehirli modelin çok şehirliye genişletilmesini.

## 2. Hedefler / Hedef olmayanlar / Başarısızlık sayılacaklar

**Hedefler**
- Açılış ekranı tam ekran bir harita. Yerler, şehirler, plan ve ayarlar haritanın üzerinde açılan
  panellerde (bottom sheet) gösterilir.
- 2D ve 3D görünüm arasında geçiş. Koyu mavi-siyah harita stili varsayılan, açık stil de seçilebilir.
- Gezi → sıralı şehirler → her şehrin kendi oteli ve yer listesi.
- Her şehir için günlere bölünmüş plan:
  - haritada her gün ayrı renkli rota çizgisi,
  - durak kartları (varış/ayrılış saati, araba/metro/yürüyüş süresi, "Amap'te aç" butonu).
- Şehirler arası panel:
  - tren (Amap verisi),
  - araba (Amap verisi),
  - uçak (tahmini),
  - önerilen seçenek,
  - bilet sitelerinin linkleri.
- Arayüz dili Rusça ve Türkmence (Latin alfabesi). Dil Ayarlar'dan değişir, varsayılan Rusça.

**Hedef olmayanlar**
- Bilet satın alma ya da bilet bilgisini kaydetme.
- Gerçek uçuş verisi.
- Otomatik çeviri.
- Sunucu, hesap sistemi.
- iOS.

**Başarısızlık sayılacaklar** (çalışsa bile)
- Haritanın Google Maps olması ya da VPN gerektirmesi.
- Amap anahtarının APK'ya gömülmesi.
- Liste ağırlıklı, haritanın ikinci planda kaldığı bir arayüz.
- Arayüzde Türkçe metin kalması.

## 3. Kısıtlar (değişmeyenler)
- Rota ve arama servisi Amap Web Servisi API. Koordinatlar uygulama içinde GCJ-02.
- Ekranlar yalnızca `AppController` ile konuşur.
- Veri telefonda (`shared_preferences`, JSON) saklanır.
- Amap kotası kısıtlı: bireysel hesapta saniyede yaklaşık 3 sorgu ve günlük sınır var. Önbellek (30 gün) korunur.

## 4. Yaklaşımlar ve seçilenler

### 4.1 Harita gösterimi
| | Yaklaşım | Artı | Eksi |
|---|---|---|---|
| A | `flutter_map` + Amap raster karoları (eski karar) | Basit, tek anahtar | Sadece 2D, koyu stil ancak renk filtresiyle taklit edilir |
| **B ✅** | **WebView içinde Amap JS API 2.0** | Gerçek 3D (yatırma, döndürme, 3D binalar), Amap'in hazır `darkblue` stili | İkinci anahtar gerekir (Web端 JS API anahtarı + güvenlik kodu), JS köprüsü yazılmalı |
| C | Resmi `amap_flutter_map` | Yerel performans | Bakımı yapılmıyor, eski |

**Kullanıcı B'yi seçti**, çünkü 3D görünüm ve koyu mavi-siyah stil açıkça istendi.
CLAUDE.md'deki "flutter_map kullanılacak" kararı bu belgeyle değişiyor. `flutter_map` ve `latlong2` bağımlılıkları kaldırılacak.

### 4.2 Çok şehir
| | Yaklaşım | Artı | Eksi |
|---|---|---|---|
| 1 | Her şehir ayrı bir `Trip` | Kod değişmez | Yolculuğun bütünü haritada görünmez |
| **2 ✅** | **`Trip` → `CityStop` listesi → otel + yerler** | Bütün yolculuk tek haritada görünür, algoritmalar aynen kullanılır | Model, planner ve controller değişir |

**Kullanıcı 2'yi seçti.**

## 5. Kullanıcının verdiği kararlar
- Görünüm iki referans görsele benzeyecek (`ref/gorsel-1-harita.png`, `ref/gorsel-2-kartlar.png`):
  - Harita kısmı 1. görsel gibi: koyu zemin, yeşil rota çizgisi, yeşil işaretler,
    altta yatay kaydırılan fotoğraflı kartlar, alt menü.
  - Kartlar ve paneller 2. görsel gibi: beyaz, büyük köşe yuvarlaklığı, mavi vurgu.
- Uygulama tamamen harita merkezli olacak. 2D ve 3D birlikte olacak, mavi-siyah görünüm.
- Dil Rusça ve Türkmence.
- Harita sadece Çin haritası (Amap). Haritadaki yazıların Çince olması sorun değil.
- Gün sayısı belli değil. Uygulama gün sayısı sormaz; yerleri günlük saat sınırına göre kendisi böler (mevcut davranış).
- Şehir değişecek ama hep Çin içinde kalınacak.
- Şehirler arası bilet uygulamaya dahil değil. Uygulama rotayı, süreyi ve saatleri göstersin,
  haritada çizsin, en iyi ulaşım yolunu önersin ve bilet sitelerini göstersin.

## 6. Tasarım

### 6.1 Veri modeli
```
Trip
  id, name
  cities: List<CityStop>          // sıralı; kullanıcı sırayı sürükleyerek değiştirir
  optimizeBy, dailyHours, dayStartMinute, returnToHotelDaily   // gezi geneli; şehir başına ayar yok (karar: Claude, basitlik için)
CityStop
  id, cityName, cityCode?          // ör. "北京市", "010"
  hotel: Place?
  places: List<Place>
  plan: TripPlan?                   // mevcut TripPlan sınıfı, şehir başına
InterCityInfo (CityStop i → i+1, önbelleğe alınır, planlamada hesaplanır)
  train: Leg?    // Amap transit city≠cityd; steps içinde tren no + istasyonlar + saatler
  driving: Leg?
  flight: Leg (estimated: true)
  recommended: TravelMode/enum (train|flight|driving)
```
- Aynı şehre iki kez gidilecekse iki ayrı `CityStop` eklenir.
- Şehir değiştiğinde (yer veya otel eklenip çıkarıldığında) sadece o şehrin planı silinir.
- **Kayıt formatı değişiyor.** Eski formatta kaydedilmiş gerçek veri yok, bu yüzden geçiş kodu
  yazılmayacak. `Storage` eski formatı görürse tek bir `CityStop`'a çevirebilir (builder'ın tercihi).

`Leg` modeline **`polyline: List<(lat,lng)>`** eklenir (GCJ-02, sadeleştirilmiş).
- Amap rotalarında `steps[].polyline` alanları birleştirilir.
- Tahmini (`estimated`) adımlarda iki nokta arasına düz çizgi çekilir.
- Önbellek ve JSON bu alanı da saklar.

### 6.2 Planlama
- `TripPlanner.plan` mantığı **şehir başına aynen** çalışır: `CityStop`'un oteli ve yerleri, gezi geneli ayarlarla.
- `AppController.planTrip(tripId)` şunları yapar:
  - her şehri sırayla planlar,
  - ardışık şehir çiftleri için `InterCityInfo` hesaplar.
  - İlerleme bilgisi şehir adıyla birlikte verilir.
- Şehirler arası hesap:
  - **Tarih:** Gezi tarihleri belli olmadığı için sorgu "yarın 08:00" ile yapılır. Saatler "örnek sefer saatleri,
    bilet sitesinden kontrol edin" notuyla gösterilir. Tarih alanı eklenmez. (karar: Claude)
  - **Tren:** `transitRoute`, şehir A'nın merkezi (ya da oteli) ile şehir B'nin merkezi (ya da oteli) arasında
    çağrılır. Railway segmentinden tren no, kalkış/varış istasyonu ve saati çıkarılır; `transitRoute` bunları
    yapılandırılmış olarak döndürecek şekilde genişletilir. Amap tren bulamazsa "tren bulunamadı" gösterilir.
  - **Araba:** `drivingRoute`.
  - **Uçak:** Mesafe < 400 km ise gösterilmez. Gösterilirse süre = kuş uçuşu / 700 km/sa + 30 dk (iniş-kalkış)
    + 180 dk (havaalanı ulaşımı, kontrol, bekleme). "Tahmini" diye işaretlenir.
  - **Önerilen:** Kapıdan kapıya en kısa süreli seçenek. Tren süresine istasyona gidiş için +60 dk eklenir.
    Araba 8 saatten uzunsa önerilmez.

### 6.3 Harita (WebView + Amap JS API 2.0)
- `webview_flutter` paketi kullanılır. Yerel bir HTML sayfası (asset) Amap JS API 2.0'ı yükler,
  `window._AMapSecurityConfig = {securityJsCode}` ayarlanır. Anahtar ve güvenlik kodu Ayarlar'dan gelir,
  sayfaya çalışma anında enjekte edilir.
- **Köprü** (JSON mesajları):
  - Flutter → JS: `setStyle(dark|light)`, `setViewMode(2D|3D)`,
    `showOverview(cities, interCityLines)`, `showCity(hotel, places, dayRoutes[], selectedDay)`,
    `focus(placeId)`, `fitBounds()`.
  - JS → Flutter: `markerTapped(id)`, `lineTapped(fromCityId,toCityId)`, `mapLongPressed(lat,lng)`, `ready`, `error`.
- **Stil:** koyu = `amap://styles/darkblue`, açık = `amap://styles/normal`.
- **3D:** `viewMode:'3D'`, `pitch: 50`. 2D'de `pitch: 0`, döndürme kapalı.
- **Rota renkleri:** her gün ayrı renk. Seçili gün yeşil (#22C55E) ve kalın, diğerleri soluk.
  Şehirler arası çizgi kesikli mavi.
- **İnternet yokken:** Harita yüklenemezse panel içerikleri yine görünür, haritada "Bağlantı yok" mesajı çıkar.
  Çevrimdışı harita **yok**.
- **JS anahtarı girilmemişse:** Harita yerine "Harita anahtarı girin" kartı gösterilir. Planlama Web Servisi
  anahtarıyla yine çalışır.

### 6.4 Ekranlar (hepsi haritanın üstünde)
```
┌───────────────────────────┐
│ ☰ Мой Китай      [2D|3D] ◐│  ← üst çubuk: gezi adı, 2D/3D, stil
│                           │
│     [ tam ekran harita ]  │
│   ●━━━━━━━━●  (gün rotası) │
│                           │
│ ┌ Пекин ┐ Сиань  Шанхай    │  ← şehir çipleri (yatay)
│ [1-й день][2-й день][3-й] │  ← gün çipleri (şehir seçiliyse; gün sayısını planner belirler, elle gün eklenmez)
│ ┌─────┐┌─────┐┌─────┐     │  ← durak kartları (yatay, fotoğraflı)
│ │foto ││foto ││foto │     │    saat · süre · [Навигация]
│ └─────┘└─────┘└─────┘     │
├───────────────────────────┤
│  🗺 Карта  ➕ Добавить  ⚙ │  ← alt menü
└───────────────────────────┘
```
- **Genel görünüm** (hiçbir şehir seçili değil): Tüm şehirler işaretli, aralarında kesikli çizgiler.
  Çizgiye dokununca **şehirler arası panel** açılır: tren / uçak / araba, önerilen rozet, bilet linkleri.
- **Şehir görünümü:** Otel ikonu, numaralı yer işaretleri ve seçili günün rotası gösterilir. Karta dokununca
  harita o yere gider. İşarete dokununca kartı öne gelir.
- **Durak detayı (panel):**
  - foto, Çince ad + kullanıcının verdiği ad, adres,
  - ziyaret süresi (değiştirilebilir), not,
  - bir sonraki adıma araba/metro/yürüyüş seçenekleri (süre, mesafe, aktarma, ücret, adımlar),
  - "Amap'te aç" butonu, silme.
- **Ekle (panel):** Üç yol var:
  - arama (şehirle sınırlı),
  - link/koordinat yapıştırma (sistem belli değilse WGS-84 mü GCJ-02 mi diye sorulur),
  - haritaya uzun basma (ters geokod ile).
  Eklenen nokta "yer" ya da "otel" olarak seçilir.
- **Şehirler (yan menü ☰):**
  - gezi listesi (oluştur/sil/yeniden adlandır, dışa/içe aktar JSON),
  - seçili gezinin şehirleri: ekle (şehir adı araması), sırala, sil.
- **Plan ayarları:** sıralama ölçütü (araba/toplu taşıma), günlük saat, gün başlangıcı, otele dönüş,
  "Planı hesapla" butonu, ilerleme çubuğu, uyarılar.
- **Ayarlar:**
  - dil (RU/TK),
  - Web Servisi anahtarı + test,
  - JS API anahtarı + güvenlik kodu,
  - harita stili varsayılanı,
  - lbs.amap.com yönergesi (kısa metin).

### 6.5 Görsel dil
- **Tema:** Uygulama teması harita stiline bağlıdır. ◐ düğmesi ikisini birlikte değiştirir.
  - Koyu (varsayılan): `darkblue` harita + koyu lacivert paneller.
  - Açık: `normal` harita + beyaz paneller.
  - Tek bir tema düğmesi var (karar: Claude, kullanıcının "mavi-siyah görünüm" isteğine göre).
  - İki görselden alınanlar: kart biçimi (fotoğraf, büyük köşe yuvarlaklığı, yeşil buton) ve alt menü.
- **Renkler:**
  - koyu tema zemini ve panelleri koyu lacivert (#0B1220 / #111A2E),
  - açık temada paneller beyaz,
  - ana renk mavi #2563EB,
  - rota ve "önerilen" yeşil #22C55E.
- **Köşeler:** kartlarda 24 px, butonlarda 16 px.
- **Font:** Rusça ve Türkmence (ý, ž, ň, ş, ä, ö, ü, ç) karakterlerini destekleyen bir font, ör. Inter ya da
  Manrope. Font asset olarak gömülür, çünkü Çin'de Google Fonts'a erişilemez.
- **Fotoğraflar:** Amap `place/detail` (`extensions=all`) `photos[0].url` alanından alınır. Fotoğraf yoksa
  kategori ikonu gösterilir. Önbellekleme builder'ın tercihi.

### 6.6 Dil
- `flutter_localizations` + ARB dosyaları: `app_ru.arb`, `app_tk.arb`.
  - `tk` Flutter'ın Material çevirilerinde yoksa: Material metinleri için `ru` kullanılır,
    uygulama metinleri `tk` olur.
- **Servislerdeki Türkçe metinler kaldırılacak.** Şu an uyarılar, ilerleme etiketleri ve adım metinlerinde
  ("durak" gibi) Türkçe yazılar var. Servisler bunun yerine kod veya yapılandırılmış veri döndürecek
  (ör. `Warning.quotaExceeded`, `TransitStep{type, line, from, to, stops}`), çeviri arayüzde yapılacak.
- Çince yer adları olduğu gibi gösterilir. `Place`'e opsiyonel `customName` eklenir.

### 6.7 Bilet linkleri
Sadece dış link olarak açılır (`url_launcher`, dış tarayıcı):
- Trip.com (tren + uçak, Rusça arayüzü var): `https://www.trip.com/trains/` ve `https://www.trip.com/flights/`
- 12306 (resmi tren sitesi): `https://www.12306.cn/`
- Qunar: `https://www.qunar.com/`

Şehir parametreli derin link kurulabilirse eklenir (builder'ın tercihi). Kurulamazsa ana sayfa açılır.

## 7. Builder'a bırakılanlar
- Widget yapısı, dosya bölümlemesi, animasyonlar.
- JS köprüsünün tam mesaj şeması (6.3'teki liste en az kapsam).
- Polyline sadeleştirme eşiği.
- Fotoğraf önbelleği.
- Eski kayıt formatının okunması.
- Test kapsamı: model JSON gidiş-dönüş, şehirler arası öneri hesabı, polyline birleştirme, çok şehirli planlama
  (sahte istemciyle) birim testleri. WebView için birim test beklenmez.

## 8. Açık riskler
- Amap transit API'sinin şehirler arası tren verisi eksik olabilir. Bu durumda tren "bulunamadı" görünür,
  kullanıcı bilet sitesine yönlendirilir.
- JS API anahtarı için Amap hesabında "Web端" anahtarı oluşturulmalı. Hesap henüz açılmadıysa harita test edilemez.
  Geliştirme sırasında anahtarsız durum (6.3) düzgün çalışmalı.
