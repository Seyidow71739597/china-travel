# Aşgabat kalkışı, Çin'de varış havalimanı ve ilk hedef — tasarım

Kaynak istek: `new_prompt.txt` §5. Kullanıcı 2026-12-10'da onayladı. Yeni gezi sistemi değildir:
tek gezinin başlangıç ayarı.

## Kapsam
- **TripSettings** (`trip_v1`): varış havalimanı adı/kodu, koordinat (GCJ-02), ilk hedef yer id'si,
  kurulum bitti mi. Kalkış sabit: Aşgabat halkara howa menzili (yalnızca gösterilir).
- **İlk açılış ekranı** (açılış animasyonundan sonra, bir kez): gömülü ~34 büyük havalimanı listesi
  + arama (ad, şehir, IATA kodu), «Koordinat bilen goş», küçük harita, ilk hedef seçimi
  (listeden / yeni myhmanhana-yer / kartadan basyp saklap), «Ýatda sakla» ve «Soňrak».
  Ayarlar'daki «Syýahatyň başlangyjy» satırı aynı ekranı açar.
- **Ana ekran kartı:** kurulum yapılmış ve ilk hedefe gidilmemişse «Havalimanı → ilk hedef ·
  mesafe · süre». Anahtar varsa Google Routes, yoksa kuş uçuşu tahmin (≈ ile işaretli).
  «Kartada görkez» çizgiyi ve iki işareti çizer; «Google Maps» araba yol tarifini havalimanından açar.
- **Rota kuralı:** başlangıç telefonun konumu (Çin içinde); yoksa varış havalimanı
  (`PlanWarning.startAirport`). İlk hedefe gidilmediyse zorunlu ilk durak
  (`StopReason.firstDestination`, «Ilkinji barjak ýeriňiz»). Gidildiyse bugünkü gibi.
- **Konum izni:** ilk istekten önce bir kez açıklama penceresi. Konum yalnızca rota hesabında alınır.

## Kapsam dışı
Uçuş takibi, bilet, Aşgabat–Çin uçuş rotası çizimi, Places ile havalimanı araması
(anahtar gelince 6. parçada).

## Riskler
Gömülü havalimanı koordinatları yaklaşık (≈1–2 km); kullanıcı koordinatla düzeltebilir.
