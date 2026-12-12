import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Web (Chrome önizleme): dosya sistemi yok; içerik oturum boyunca bellekte tutulur.
final _memory = <String, Uint8List>{};

Future<(String, int)> persist(PlatformFile f, String ext) async {
  final bytes = await f.readAsBytes();
  final path = 'mem://${DateTime.now().microsecondsSinceEpoch}.$ext';
  _memory[path] = bytes;
  return (path, bytes.length);
}

Future<void> remove(String path) async => _memory.remove(path);

/// Web'de görüntüleyici yol değil içerik ister.
Future<Uint8List?> read(String path) async => _memory[path];

Future<bool> exists(String path) async => _memory.containsKey(path);

Future<String> writeBytes(Uint8List bytes, String ext) async {
  final path = 'mem://${DateTime.now().microsecondsSinceEpoch}.$ext';
  _memory[path] = bytes;
  return path;
}

Future<Uint8List?> readBytes(String path) async => _memory[path];
