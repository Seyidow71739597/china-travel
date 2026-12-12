import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Seçilen belgeyi uygulama klasörüne kopyalar (asıl dosya silinse de kalır).
Future<(String, int)> persist(PlatformFile f, String ext) async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/files');
  await dir.create(recursive: true);
  final target = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}.$ext');
  final sink = target.openWrite();
  await sink.addStream(f.readAsByteStream());
  await sink.close();
  return (target.path, await target.length());
}

Future<void> remove(String path) async {
  try {
    await File(path).delete();
  } catch (_) {
    // zaten yok
  }
}

Future<Uint8List?> read(String path) async => null;

Future<bool> exists(String path) => File(path).exists();

/// Uygulamanın ürettiği dosyayı (ör. Word) `files/` klasörüne yazar.
Future<String> writeBytes(Uint8List bytes, String ext) async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/files');
  await dir.create(recursive: true);
  final target = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}.$ext');
  await target.writeAsBytes(bytes, flush: true);
  return target.path;
}

/// Dosyanın içeriği (ör. logo); okunamazsa null.
Future<Uint8List?> readBytes(String path) async {
  try {
    return await File(path).readAsBytes();
  } catch (_) {
    return null;
  }
}
