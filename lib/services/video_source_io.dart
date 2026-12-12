import 'dart:io';

import 'package:video_player/video_player.dart';

VideoPlayerController controllerFor(String path) => VideoPlayerController.file(File(path));
