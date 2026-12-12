# Duşuşyk: tek soru, Indiki / Yzyna, sol panel — kısa tasarım

2026-12-12, kullanıcı kararı A (açılır sol panel). Neden: 360 soruluk görüşmede bütün kartlar bir ekranda
çizildiği için telefon kasıyor; kullanıcı soruları sırayla, tek tek geçmek ve istatistiği görmek istiyor.

## Yaklaşımlar
- **A (seçilen):** üstte kısa özet çubuğu, ☰ ile açılan sol panel (istatistik + Jogapsyz / Jogaply sekmeleri).
  Soru alanı geniş kalır.
- B: sürekli görünen dar sol sütun. Telefonda soru ve ✗/✓ tablosu daralıyordu; kullanıcı A'ya döndü.

## Davranış
- Görüşme ekranı her seferinde tek soru kartı gösterir (yalnız o kart çizilir). Altta «Yzyna» ve «Indiki»;
  ilk soruda Yzyna, son soruda Indiki kapalı. Son sorunun altında görüşme belliği ve «Duşuşygy tamamla».
- Üstte kısa çubuk: ☰ (paneli açar), «3 / 34», ilerleme çubuğu, ölçütlü sorular varsa ✓/✗ sayısı.
  Kilit ve «Başla» uyarıları çubuğun altında kalır.
- Sol panel (Drawer, sola kaydırınca da açılır): yer/ad, durum, tarih, ilerleme ve özet rozetleri (bugünkü üst
  kartın içeriği); altında iki sekme: «Jogapsyz» ve «Jogaply». Liste tembel (`ListView.builder`); satırda soru
  numarası, adı ve ✓/✗ işareti; dokununca o soruya gidilir ve panel kapanır.
- Aramadan / garaşylýanlardan gelinince doğrudan o soru açılır ve vurgulanır.
- Cevap kaydı, kilit, ekler, ✗/✓ davranışı değişmez.
