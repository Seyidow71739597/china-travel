# Yer ikonları: site ikonu ve «Ýer» seçeneği — kısa tasarım

2026-12-12, kullanıcı kararları: site ikonu önce; yeni «Ýer» seçeneği; mevcut yerler değişmez;
site ikonu her yerde.

## İstek
Sitesi girilen yer (fabrika) haritada ve listelerde kendi sitesinin ikonuyla görünsün. Sitesi ya da
ikonu olmayan yer konum (pin) ikonuyla görünsün; Fabrik ikonu yalnız elle seçilince. Elle seçme
alanına Konum ikonu eklensin.

## Davranış
- Yeni kategori `PlaceCategory.location` («Ýer» / «Место», pin ikonu, mavi), seçicide ilk sırada ve yeni
  yerlerde varsayılan. «Başga» artık üç nokta ikonu. Mevcut yerlerin kategorisi değişmez.
- İkon önceliği: site ikonu → elle seçilen kategori ikonu.
- Site ikonu (`services/favicon_service.dart`): sitenin sayfasındaki `<link rel="…icon…">` (önce
  apple-touch-icon), yoksa `/favicon.ico`, o da yoksa Google'ın ikon servisi. Yalnız PNG/ICO/JPEG/GIF/WebP
  kabul (SVG değil). 8 sn zaman aşımı.
- İkon bir kez indirilir, `files/` içine yazılır (`Place.iconPath`, hangi siteden olduğu `Place.iconSite`);
  internetsiz de görünür, QR aktarımıyla taşınır. Site değişince yeniden, silinince ikon da silinir.
  İndirme: açılışta eksikler için ve yer eklenip/düzenlenince; başarısızsa sonraki açılışta yeniden.
- Görünüm: harita işaretinde beyaz daire içinde ikon (rota sırasındaki işaret numara göstermeye devam eder),
  çizelge, yer listesi ve yer detayında kutucukta ikon.
- Web önizlemesinde tarayıcı başka sitelerden indirmeye izin vermez (CORS): kategori ikonu görünür.

## Kapsam dışı
İkonu elle yükleme, SVG ikonlar.
