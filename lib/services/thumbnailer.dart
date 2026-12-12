import '../models/library.dart';
import 'thumb_render_stub.dart' if (dart.library.io) 'thumb_render_io.dart' as impl;

/// Kapak resmi üreten türler: Excel'in ilk sayfası kapak olarak bir şey anlatmaz, ikon kalır.
const kThumbKinds = {DocKind.pdf, DocKind.powerpoint, DocKind.word};

/// Belgenin ilk sayfasını/slaytını küçük PNG olarak cihaza kaydeder; olmazsa null.
abstract class Thumbnailer {
  Future<String?> create(LibraryDoc d);
}

class DeviceThumbnailer implements Thumbnailer {
  @override
  Future<String?> create(LibraryDoc d) => impl.createThumb(d);
}
