import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'photo_service.dart';
import 'video_player_source.dart';
import 'video_store_stub.dart' if (dart.library.io) 'video_store_io.dart' as store;

/// Saklanan wideo: ýoly, ululygy, dowamlylygy (okalyp bilinmese null).
class PickedVideo {
  const PickedVideo({required this.path, required this.size, this.durationMs});
  final String path;
  final int size;
  final int? durationMs;
}

/// Wideo çekmek / galereýadan almak, programma klasöründe bir nusga saklamak.
abstract class VideoService {
  /// Ýatyrylsa boş.
  Future<List<PickedVideo>> pick(PhotoSource source);

  /// Wideo klasöründäki faýllar (ammar maglumaty we arassalamak üçin).
  Future<List<({String path, int size})>> files();
  Future<void> delete(String path);
}

class DeviceVideoService implements VideoService {
  final _picker = ImagePicker();

  @override
  Future<List<PickedVideo>> pick(PhotoSource source) async {
    final x = await _picker.pickVideo(source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery);
    if (x == null) return const [];
    final path = kIsWeb ? x.path : await store.copyVideo(x.path, await store.videosDir());
    final size = kIsWeb ? await x.length() : await store.fileSize(path);
    return [PickedVideo(path: path, size: size, durationMs: await _duration(path))];
  }

  /// Dowamlylyk oýnadyjydan okalýar; başartmasa ýa-da gijikse null (wideo ýene-de saklanýar).
  Future<int?> _duration(String path) async {
    final c = videoController(path);
    try {
      await c.initialize().timeout(const Duration(seconds: 10));
      return c.value.duration.inMilliseconds;
    } catch (_) {
      return null;
    } finally {
      unawaited(c.dispose());
    }
  }

  @override
  Future<List<({String path, int size})>> files() async => store.listVideos(await store.videosDir());

  @override
  Future<void> delete(String path) => store.remove(path);
}
