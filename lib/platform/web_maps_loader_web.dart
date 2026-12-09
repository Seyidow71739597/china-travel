import 'package:web/web.dart' as web;

/// Chrome'da Google Maps JS betiğini anahtarla yükler (anahtar index.html'e yazılmaz).
Future<void> loadGoogleMapsScript(String key) async {
  if (key.isEmpty) return;
  final script = web.HTMLScriptElement()
    ..src = 'https://maps.googleapis.com/maps/api/js?key=$key'
    ..async = true;
  web.document.head!.append(script);
  try {
    await script.onLoad.first.timeout(const Duration(seconds: 10));
  } catch (_) {
    // yüklenemedi (bağlantı yok); uygulama yine açılır
  }
}
