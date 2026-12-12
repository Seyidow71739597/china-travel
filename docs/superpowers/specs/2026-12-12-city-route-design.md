# Şehir sıralı, tarihli rota + zawod saparı — kısa tasarım

2026-12-12, kullanıcı kararları: «Şehir sırası + tarih», adresi bulunamayan fabrika «şehir merkezi + not».
Örnek: `Design-png/Rota/…jpg` — China Factory Visit Plan, 16–30 Aralık, başlangıç Ürümçi;
Huocheng → Pekin → Langfang → Huai'an → Changzhou; 8 fabrika.

## Sorun
Planlayıcı bütün yerleri tek bir araba turu gibi sıralıyor. Çin çapında bir gezide Ürümçi→Pekin
2400 km araba yolu sayılıyor; şehir sırası ve tarih yok.

## Yaklaşımlar
1. **Gezi aşamaları (seçilen):** `TripSettings.stages` = sıralı şehirler (ad + nokta), `startDate`,
   `endDate`. Her yer en yakın aşamaya düşer; sıralama yalnız aşama içinde yapılır, aşamalar verilen
   sırayla gelir. 300 km'den uzun aşama geçişi uçuş ayağıdır.
2. Yere elle şehir yazdırmak: her yer için ekstra iş, unutulan yer plana yanlış girer.
3. Yalnız tarih + mevcut algoritma: şehir sırası resimdekiyle aynı olmayabilir, uçuş yok.

## Davranış
- Aşama yoksa planlayıcı eskisi gibi çalışır (geriye uyumlu).
- Aşama varsa: başlangıç (konum / elle / varış havalimanı) → aşama 1 yerleri (aşama içinde en kısa
  sıra) → aşama 2 … Her aşama yeni günde başlar (`DayPlan.stage`); günlük saat ayarı varsa aşama
  içinde ayrıca bölünür. Gün tarihi = `startDate + gün sırası`. Son gün `endDate`'i geçerse uyarı
  (`PlanWarning.beyondEndDate`).
- Uçuş ayağı (`Leg.flight`): mesafe kuş uçuşu, süre ≈ 3 sa (havalimanı) + mesafe / 700 km/sa;
  haritada düz kesikli çizgi, çizelgede uçak simgesi.
- Çizelgede aşama değişince başlık: «2 · Pekin · 18.12–19.12».
- Gezi ayarında: başlangıç/bitiş tarihi, şehir sırası (yukarı/aşağı, sil, yerden ekle + ad).
- Sazlamalar → «Zawod saparyny goş»: örnek planı (6 şehir, 8 fabrika, tarihler, Ürümçi varış)
  ekler; aynı adlı yer varsa tekrar eklemez. Veriler `assets/trip_preset.json` dosyasında; dosya git'e
  girmez (açık depoda tedarikçi planı olmasın), yoksa buton görünmez.

## Fabrika bilgileri (internet araştırması, 2026-12-12)
Adresi doğrulanan: CCGrass (Huai'an Ekonomik Kalkınma Bölgesi, Guangzhou East Rd 66), Torchgrass
(Pekin Chaoyang ofisi; fabrika Huairou), Runyi (Changzhou, Zouqu sanayi bölgesi 27). Diğerleri şehir
merkezinde, notta «salgy anyklanmaly». Bulunan her bilgi kaynağıyla notta.

## Kapsam dışı
Gerçek uçuş/tren tarifeleri, otel, aşama için ayrı gün sayısı ayarı.
