import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/video_store_io.dart';

void main() {
  test('wideo kopyasy: şol bir içerik bir gezek saklanýar; başga içerik aýry; giňeltme saklanýar', () async {
    final tmp = await Directory.systemTemp.createTemp('vid');
    addTearDown(() => tmp.delete(recursive: true));
    final dir = Directory('${tmp.path}/videos');
    Future<String> src(String name, List<int> bytes) async {
      final f = File('${tmp.path}/$name');
      await f.writeAsBytes(bytes);
      return f.path;
    }

    final big = List<int>.generate(3 << 20, (i) => i % 251);
    final a = await copyVideo(await src('a.mp4', big), dir);
    final b = await copyVideo(await src('b.MP4', big), dir);
    final c = await copyVideo(await src('c.mov', [...big.take(100), 7, ...big.skip(101)]), dir);
    expect(a, b);
    expect(a.endsWith('.mp4'), isTrue);
    expect(c, isNot(a));
    expect(c.endsWith('.mov'), isTrue);
    expect(dir.listSync().length, 2);
    expect(await File(a).length(), big.length);

    final files = await listVideos(dir);
    expect(files.map((f) => f.size), [big.length, big.length]);
  });
}
