import 'package:image_picker/image_picker.dart';

import 'photo_store_stub.dart' if (dart.library.io) 'photo_store_io.dart' as store;

enum PhotoSource { camera, gallery }

/// Fotoğraf seçer/çeker ve kalıcı yere kopyalar.
abstract class PhotoService {
  /// Kalıcı dosya yolları (galeriden birden çok, kameradan bir); vazgeçilirse boş.
  Future<List<String>> pick(PhotoSource source);
  Future<void> delete(String path);
}

class DevicePhotoService implements PhotoService {
  final _picker = ImagePicker();

  @override
  Future<List<String>> pick(PhotoSource source) async {
    final List<XFile> picked;
    if (source == PhotoSource.camera) {
      final x = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 85);
      picked = x == null ? const [] : [x];
    } else {
      picked = await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 85);
    }
    return [for (final x in picked) await store.persist(x)];
  }

  @override
  Future<void> delete(String path) => store.remove(path);
}
