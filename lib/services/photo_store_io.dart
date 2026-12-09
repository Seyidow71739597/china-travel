import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Seçilen fotoğrafı uygulama klasörüne kopyalar (galeriden silinse de kalır).
Future<String> persist(XFile x) async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
  await dir.create(recursive: true);
  final ext = x.path.contains('.') ? x.path.substring(x.path.lastIndexOf('.')) : '.jpg';
  final target = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}$ext';
  await x.saveTo(target);
  return target;
}

Future<void> remove(String path) async {
  try {
    await File(path).delete();
  } catch (_) {
    // zaten yok
  }
}
