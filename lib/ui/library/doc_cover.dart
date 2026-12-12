import 'package:flutter/material.dart';

import '../../models/library.dart';
import '../files/doc_badge.dart';
import 'thumb_image.dart';

/// Belge kapağı: cihazda saklanan küçük resim varsa o, yoksa renkli tür ikonu.
class DocCover extends StatelessWidget {
  const DocCover({super.key, required this.doc});

  final LibraryDoc doc;

  @override
  Widget build(BuildContext context) {
    final color = docKindColor(doc.kind);
    final thumb = doc.thumbPath;
    final fallback = Container(
      color: color.withValues(alpha: 0.10),
      alignment: Alignment.center,
      child: Icon(docKindIcon(doc.kind), size: 40, color: color),
    );
    if (thumb == null || thumb.isEmpty) return fallback;
    return thumbImage(thumb, fallback);
  }
}
