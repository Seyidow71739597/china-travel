import 'package:image_picker/image_picker.dart';

/// Web (Chrome önizleme): dosya sistemi yok; tarayıcıdaki geçici adres kullanılır.
Future<String> persist(XFile x) async => x.path;

Future<void> remove(String path) async {}
