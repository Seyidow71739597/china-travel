import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

typedef VideoFile = ({String path, int size});

Future<Directory> videosDir() async => Directory('${(await getApplicationDocumentsDirectory()).path}/videos');

/// Wideony [dir] içine kopyalar. Ad içerikten (başy, soňy we ululygy) çykarylýar: şol bir wideo ikinji gezek
/// kopyalanmaýar, bar bolan ýol gaýtarylýar. Uly faýl hem bölekleýin okalýar (programma doňmaýar).
Future<String> copyVideo(String srcPath, Directory dir) async {
  final src = File(srcPath);
  final size = await src.length();
  const chunk = 1 << 20;
  final bytes = <int>[
    ...await src.openRead(0, size < chunk ? size : chunk).expand((b) => b).toList(),
    if (size > chunk) ...await src.openRead(size - chunk, size).expand((b) => b).toList(),
  ];
  final hash = sha1.convert(bytes).toString().substring(0, 20);
  final dot = srcPath.lastIndexOf('.');
  final ext =
      dot < 0 || dot < srcPath.lastIndexOf(Platform.pathSeparator) ? '.mp4' : srcPath.substring(dot).toLowerCase();
  await dir.create(recursive: true);
  final target = File('${dir.path}/$hash-$size$ext');
  if (!await target.exists() || await target.length() != size) await src.copy(target.path);
  return target.path;
}

/// Klasördäki wideolar, ady boýunça.
Future<List<VideoFile>> listVideos(Directory dir) async {
  if (!await dir.exists()) return const [];
  final out = <VideoFile>[];
  await for (final e in dir.list()) {
    if (e is File) out.add((path: e.path, size: await e.length()));
  }
  out.sort((a, b) => a.path.compareTo(b.path));
  return out;
}

Future<int> fileSize(String path) => File(path).length();

Future<void> remove(String path) async {
  try {
    await File(path).delete();
  } catch (_) {
    // eýýäm ýok
  }
}
