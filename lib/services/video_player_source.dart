import 'package:video_player/video_player.dart';

import 'video_source_stub.dart' if (dart.library.io) 'video_source_io.dart' as src;

/// Ýol üçin oýnadyjy: telefonda faýl, brauzerde wagtlaýyn salgy.
VideoPlayerController videoController(String path) => src.controllerFor(path);
