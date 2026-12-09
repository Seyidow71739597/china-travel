import 'dart:io';

/// Kısa linkleri (maps.app.goo.gl, surl.amap.com ...) yönlendirmeleri izleyerek
/// tam adrese çevirir. Not: Google kısa linkleri Çin'de VPN olmadan açılmaz.
class LinkResolver {
  static Future<String> resolve(String url, {int maxHops = 6}) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent =
          'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/120 Mobile';
    try {
      var current = Uri.parse(url);
      for (var i = 0; i < maxHops; i++) {
        final req = await client.getUrl(current);
        req.followRedirects = false;
        final res = await req.close().timeout(const Duration(seconds: 10));
        await res.drain<void>();
        final loc = res.headers.value(HttpHeaders.locationHeader);
        if (res.isRedirect && loc != null) {
          current = current.resolve(loc);
          continue;
        }
        break;
      }
      return current.toString();
    } finally {
      client.close(force: true);
    }
  }
}
