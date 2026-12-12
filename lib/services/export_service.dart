import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'file_store_stub.dart' if (dart.library.io) 'file_store_io.dart' as store;

const docxMime = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
const xlsxMime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const pptxMime = 'application/vnd.openxmlformats-officedocument.presentationml.presentation';

/// Telefona kaydederken dosya türü.
String mimeForExt(String ext) => switch (ext.toLowerCase()) {
      'pdf' => 'application/pdf',
      'docx' => docxMime,
      'xlsx' => xlsxMime,
      'pptx' => pptxMime,
      'zip' => 'application/zip',
      _ => 'application/octet-stream',
    };

/// Uygulamanın ürettiği dosyalar: uygulama klasörüne yazma, okuma ve telefona kaydetme.
abstract class ExportService {
  /// Uygulama klasörüne yazar, yolunu döndürür.
  Future<String> writeAppFile(Uint8List bytes, String ext);

  /// Okunamazsa null.
  Future<Uint8List?> read(String path);

  /// Sistemin «farklı kaydet» penceresi; vazgeçilirse false.
  Future<bool> saveAs(String fileName, Uint8List bytes, String mimeType);
}

class DeviceExportService implements ExportService {
  @override
  Future<String> writeAppFile(Uint8List bytes, String ext) => store.writeBytes(bytes, ext);

  @override
  Future<Uint8List?> read(String path) => store.readBytes(path);

  @override
  Future<bool> saveAs(String fileName, Uint8List bytes, String mimeType) async {
    try {
      return await FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: mimeType) != null;
    } catch (_) {
      return false;
    }
  }
}
