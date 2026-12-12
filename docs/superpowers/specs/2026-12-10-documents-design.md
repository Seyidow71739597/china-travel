# Belgeler (Resminamalar) ve Faýllar kütüphanesi — tasarım

Kaynak istek: `new_prompt.txt` §7, §8 (P0). Kullanıcı 2026-12-10'da onayladı.

## Amaç
Fabrika katalogları, fiyat listeleri, sözleşmeler ve sunumlar her yere bağlı olarak
telefonda saklansın ve internetsiz, uygulama içinde açılsın.

## Kapsam
- Türler: PDF, DOCX, XLSX, PPTX. Android dosya seçicisi, çoklu seçim.
- Seçilen dosya `<appDocs>/files/<id>.<ext>` olarak kopyalanır (asıl dosya silinse de çalışır).
- Kayıt: `Attachment { id, placeId, name, ext, size, addedAt, path }`,
  `shared_preferences` anahtarı `attachments_v1`. Tek liste: yer detayı ve Faýllar aynı kaydı okur.
- Yer detayı: fotoğrafların altında «Resminamalar» bölümü, «Faýl goş», dokun → aç, onaylı sil.
- Ana ekran: Ayarlar'ın yanında klasör butonu → «Faýllar» ekranı.
  - Tür filtresi (Ählisi / PDF / Word / Excel / PowerPoint) ve kategori filtresi birlikte çalışır.
  - Kart: tür ikonu, ad, yer, kategori, boyut, tarih. Dokun → aç, onaylı sil.
- Görüntüleyici: `office_viewer` 0.1.0 (MIT, internetsiz, saf Dart; PDF Android `PdfRenderer`).
  Üstte ad, «3 / 12», önceki/sonraki, PDF'te arama. Hata ve şifre ekranları tk/ru.
- Silinen yerin dosyaları ekranda gizlenir; uygulama yeniden açılınca (geri alma bitmiştir)
  diskten silinir. «Hepsini sil» dosyaları hemen siler.

## Kapsam dışı
Düzenleme, paylaşma, dışa aktarma, bulut. Eski (.doc/.xls/.ppt) türler seçilemez.

## Yaklaşımlar
1. **office_viewer (seçildi)** — tek paket, dört tür, internetsiz; web önizlemede denendi
   (Word/Excel/PowerPoint/PDF düzgün; web'de bazı Çince karakterler kutu, Android sistem fontu kullanır).
2. WebView + docx-preview / PptxViewJS — daha çok parça, köprü kodu; gerek kalmadı.
3. Dış uygulamada açmak — kullanıcı uygulama içi istedi.

## Riskler
- Gerçek telefonda henüz denenmedi (emülatör yok). APK'da kontrol edilecek.
- Excel formülleri hesaplanmaz; dosyada kayıtlı sonuç gösterilir.
