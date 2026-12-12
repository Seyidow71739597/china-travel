import 'package:flutter/widgets.dart';

import 'thumb_image_stub.dart' if (dart.library.io) 'thumb_image_io.dart' as impl;

/// Cihazdaki kapak resmi; okunamazsa [fallback].
Widget thumbImage(String path, Widget fallback) => impl.thumbImage(path, fallback);
