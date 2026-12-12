import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/attachment.dart';
import 'file_store_stub.dart' if (dart.library.io) 'file_store_io.dart' as store;

/// Seçilip uygulama klasörüne kopyalanmış belge.
class PickedDoc {
  const PickedDoc({required this.name, required this.ext, required this.size, required this.path});
  final String name;
  final String ext;
  final int size;
  final String path;
}

/// Belge seçer ve kalıcı yere kopyalar.
abstract class FileService {
  /// Vazgeçilirse boş.
  Future<List<PickedDoc>> pick();
  Future<void> delete(String path);
}

class DeviceFileService implements FileService {
  @override
  Future<List<PickedDoc>> pick() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: kDocExtensions);
    final out = <PickedDoc>[];
    for (final f in files) {
      final ext = f.name.contains('.') ? f.name.substring(f.name.lastIndexOf('.') + 1).toLowerCase() : '';
      if (docKindOf(ext) == null) continue;
      final (path, size) = await store.persist(f, ext);
      out.add(PickedDoc(name: f.name, ext: ext, size: size, path: path));
    }
    return out;
  }

  @override
  Future<void> delete(String path) => store.remove(path);
}

/// Yalnızca web önizlemesi: bellekteki içerik (telefonda null, görüntüleyici yolu kullanır).
Future<Uint8List?> webBytes(String path) => store.read(path);

/// Belgenin dosyası hâlâ yerinde mi (depolama bilgisi için; dosya silinmez).
Future<bool> fileExists(String path) => store.exists(path);
