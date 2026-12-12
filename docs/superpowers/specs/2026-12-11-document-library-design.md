# Kitaphana (belge kütüphanesi) — tasarım

Kaynak: kullanıcının 2026-12-11 tarihli «Digital Document Library» metni ve kararları.

## Amaç
Yerlerden ve rotadan bağımsız, her gün kullanılabilen kişisel belge kütüphanesi
(PDF, DOCX, XLSX, PPTX). Belgeler sıfır ya da daha çok yere bağlanabilir; dosya kopyalanmaz.

## Kullanıcı kararları
- Giriş: alttaki sekme çubuğu (Karta | Kitaphana), haritayla aynı seviyede.
- Faýllar ekranındaki belgeler ve yer bağlantıları kaybolmadan taşınır.
- Depolama: mevcut JSON (shared_preferences). Birkaç yüz belgeyle performans doğrulanır.
- `office_viewer` korunur; dört biçim örnek dosyalarla denenir, eksik varsa en uygun çözüm.
- Ek: belge kapakları (PDF ilk sayfa, PPTX ilk slayt; cihazda saklanır, yeniden üretilmez),
  açıklama (aramaya girer), okumaya devam (PDF sayfası / PPTX slaytı, son erişim tarihi).
- Kütüphane ile harita birbirine bağımlı değil.

## Teknik kararlar (benim)
- Model `lib/models/library.dart`: `LibraryDoc`, `DocCategory`, `DocLink` (çoka-çok).
  Okuma geçmişi belgenin üstünde (`lastOpenedAt`, `lastPosition`).
- Hazır kategoriler sabit kimlikli (`company`, `catalog`, `prices`, `contracts`, `technical`,
  `financial`, `travel`, `other`); adları ARB'den. Özel kategorinin tek adı vardır
  (tk ve ru alanlarına aynı yazılır). Silinen kategorinin belgeleri `other`'a geçer.
- `LibraryController` (`lib/state/library_controller.dart`) yerleri bilmez; yalnızca
  `locationId` metni tutar. `AppController.library` üzerinden erişilir (ekranlar yine yalnız
  AppController ile konuşur). Yer silinince yalnız bağlantılar kalkar, belge kalır.
- Depolama anahtarı `library_v1` (`{docs, categories, links}`); `attachments_v1` bir kez taşınır
  (yeri olmayan eski belge de bağlantısız olarak korunur).

## Aşamalar
1. Veri modeli, içe aktarma, taşıma, yer ↔ belge bağlantısı.
2. Kitaphana arayüzü (alt sekme, arama, süzgeçler, ızgara/liste, sıralama, ayrıntı ekranı).
3. Görüntüleyiciler (örneklerle deneme), kapaklar, okumaya devam.
4. Ayarlarda depolama bilgisi, son testler.
