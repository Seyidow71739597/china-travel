# Belgeler ve Faýllar — uygulama planı

> Inline yürütme (ajan yok). Her görev: önce test (kırmızı), sonra kod (yeşil), commit + main'e ileri sarma.

**Spec:** `docs/superpowers/specs/2026-12-10-documents-design.md`

## Global kurallar
- Arayüz metni yalnızca `app_tk.arb` / `app_ru.arb`; ikonlar Lucide.
- Ekranlar yalnızca `AppController` ile konuşur.
- Paketler: `office_viewer: ^0.1.0`, `file_picker: ^13.6.1`.

## Review Focus
- Vazgeçilen seçim (boş liste) hiçbir kayıt eklememeli.
- Yer silinip geri alınırsa dosyaları geri gelmeli (silinmeden önce diske dokunulmamalı).
- Bozuk / şifreli dosya çökme yerine tk/ru hata göstermeli.
- Uygulama kapanıp açılınca dosyalar kalmalı; silinen yerin dosyaları temizlenmeli.
- İki filtre birlikte; boş sonuçta boş durum metni.

### Görev 1: Model + kayıt
- `lib/models/attachment.dart`: `enum DocKind { pdf, word, excel, powerpoint }`,
  `DocKind? docKindOf(String ext)`, `Attachment` (+ `kind`, toJson/fromJson).
- `Storage.loadAttachments()` / `saveAttachments(List<Attachment>)` (`attachments_v1`).
- Test: models_test — json gidiş-dönüş, `docKindOf('PDF') == pdf`, bilinmeyen uzantı null.

### Görev 2: Dosya servisi + controller
- `lib/services/file_service.dart`: `PickedDoc { name, ext, size, path }`,
  `abstract FileService { Future<List<PickedDoc>> pick(); Future<void> delete(String path); }`,
  `DeviceFileService` (file_picker → `file_store_io.dart` / `file_store_stub.dart`).
- Controller: `attachments` (yeri olanlar, yeniden eskiye), `attachmentsFor(placeId)`,
  `addAttachments(placeId)`, `removeAttachment(id)`; `load()` yetim temizliği; `clearPlaces()` hepsini siler.
- Testler (app_controller_test): ekleme, vazgeçme, silme dosyayı da siler, yer silinince gizlenir
  ve geri alınca döner, yeniden yüklemede yetim silinir, clearPlaces siler.

### Görev 3: Görüntüleyici + ortak parçalar
- `lib/ui/files/doc_badge.dart` (`DocBadge(kind)`), `lib/ui/files/file_format.dart`
  (`formatSize(int)`, `formatDate(DateTime)`), `lib/ui/files/document_viewer.dart`
  (`DocumentViewerScreen(attachment)`; `openDocument(context, a)`), `confirmDeleteFile(context)`.
- Testler: formatSize (`512 B`, `1.2 MB`), viewer hata ekranı tk metni (FakeOfficeEngine openError).

### Görev 4: Yer detayında Resminamalar
- place_detail_sheet: başlık, `+ Faýl goş` (key `add-file`), satırlar (key `file-<id>`),
  sil (key `delete-file-<id>`) → onay → `removeAttachment`.
- Test: panels_test — satırlar görünür, onaylı silme kaldırır.

### Görev 5: Faýllar ekranı
- `lib/ui/files/files_screen.dart`; home'da `open-files` butonu.
- Filtre çipleri: `kind-all`, `kind-<name>`, `fcat-<name>`; boş durum `filesEmpty`.
- Test: home/panels — buton açar, tür ve kategori filtresi birlikte, silme.
