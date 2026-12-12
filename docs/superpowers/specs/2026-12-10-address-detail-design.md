# Otel kategorisi, Çince/İngilizce adres ve yeni detay ekranı — tasarım

Kaynak istek: `new_prompt.txt` §5.3 (otel), §9, §10. Kullanıcı 2026-12-10'da onayladı.

## Kapsam
1. `PlaceCategory.hotel` («Myhmanhana» / «Гостиница»), turkuaz `#0D9488`, `LucideIcons.bedDouble`.
   Rota hesabında ayrı işlem yok; rezervasyon yok.
2. `Place` yeni isteğe bağlı alanlar: `nameEn`, `nameZh`, `addressEn`, `addressZh`, `phone`.
   Eski alanlar (`address`, `website`, `note`) kalır.
3. Detay ekranı sırası: ad + renkli kategori, küçük harita (etkileşimsiz; anahtar varsa Google,
   yoksa OSM), adres + koordinat + «Adresi görkez», site + telefon (dokununca arar), kategori,
   süre, not, suratlar, resminamalar, Git, Baryldy, «Atlar we salgylar» açılır bölümü, sil.
4. «Adresi görkez» tam ekranı: büyük Çince ad ve adres (yoksa İngilizce, o da yoksa genel adres),
   küçük İngilizce, koordinat; «Salgyny göçür» (Çince → İngilizce → genel) ve «Koordinaty göçür».

## Yaklaşımlar
- Ayrı tam ekran sürücü kartı (seçildi) — büyük yazı, şoföre telefonu uzatmak kolay.
- Detayın içinde büyütülmüş metin — kalabalık, okunması zor.

## Builder'a kalanlar
Küçük haritanın yüksekliği (≈140 px), açılır bölümün varsayılan kapalı olması.
