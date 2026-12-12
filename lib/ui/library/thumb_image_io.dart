import 'dart:io';

import 'package:flutter/widgets.dart';

Widget thumbImage(String path, Widget fallback) => Image.file(
      File(path),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      errorBuilder: (_, __, ___) => fallback,
    );
