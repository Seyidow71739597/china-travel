import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:office_viewer/office_viewer.dart';
import 'package:path_provider/path_provider.dart';

import '../models/library.dart';

/// Kapak genişliği (piksel); ızgara kartı için yeterli, dosya küçük kalır.
const _thumbWidth = 360.0;

/// İlk sayfayı office_viewer ile çizer, uygulama klasörüne PNG yazar.
Future<String?> createThumb(LibraryDoc d) async {
  final c = OfficeDocumentController();
  try {
    await c.load(DocumentSource.file(d.path, fileName: d.originalFileName));
    final handle = c.handle;
    if (handle == null || c.parts.isEmpty) return null;
    final info = c.parts.first;
    // çok büyük sayfada yalnız üst kısım (görünen kapak zaten orası)
    final region = Rect.fromLTWH(
        0, 0, math.min(info.size.width, 1200), math.min(info.size.height, 1600));
    final tile = await handle.renderTile(TileRequest(
      partIndex: 0,
      region: region,
      scale: math.min(4.0, _thumbWidth / math.max(1.0, region.width)),
      partRevision: info.revision,
    ));
    final ui.Image image;
    switch (tile) {
      case ImageTile(image: final i):
        image = i;
      case PixelTile():
        image = await tile.toImage();
        tile.dispose();
    }
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (png == null) return null;
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/thumbs');
    await dir.create(recursive: true);
    final file = File('${dir.path}/${d.id}.png');
    await file.writeAsBytes(png.buffer.asUint8List(), flush: true);
    return file.path;
  } catch (_) {
    return null; // bozuk, şifreli ya da çizilemedi: ikon kalır
  } finally {
    c.dispose();
  }
}
