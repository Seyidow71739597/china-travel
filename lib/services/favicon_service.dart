import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Sitenin ikonu: resmin baytları ve uzantısı.
class Favicon {
  final Uint8List bytes;
  final String ext;
  const Favicon(this.bytes, this.ext);
}

/// Kullanıcının yazdığı site adresi; şema yoksa https. Geçersizse null.
Uri? siteUri(String website) {
  final s = website.trim();
  if (s.isEmpty || s.contains(RegExp(r'\s'))) return null;
  final u = Uri.tryParse(s.contains('://') ? s : 'https://$s');
  if (u == null || !u.isScheme('http') && !u.isScheme('https') || !u.host.contains('.')) return null;
  return u;
}

final _linkTag = RegExp(r'<link\b[^>]*>', caseSensitive: false);
final _attr = RegExp(r'''([a-zA-Z-]+)\s*=\s*("([^"]*)"|'([^']*)'|([^\s>]+))''');

/// Sayfadaki ikon bağlantıları: önce apple-touch-icon (büyük), sonra diğerleri; SVG atlanır.
List<Uri> iconLinks(String html, Uri base) {
  final touch = <Uri>[], other = <Uri>[];
  for (final tag in _linkTag.allMatches(html)) {
    final a = <String, String>{
      for (final m in _attr.allMatches(tag.group(0)!))
        m.group(1)!.toLowerCase(): m.group(3) ?? m.group(4) ?? m.group(5) ?? '',
    };
    final rel = (a['rel'] ?? '').toLowerCase().split(RegExp(r'\s+'));
    final href = (a['href'] ?? '').trim();
    final isTouch = rel.any((r) => r.startsWith('apple-touch-icon'));
    if (href.isEmpty || !isTouch && !rel.contains('icon')) continue;
    if ((a['type'] ?? '').contains('svg') || href.toLowerCase().split('?').first.endsWith('.svg')) continue;
    final u = Uri.tryParse(href);
    if (u == null) continue;
    final abs = base.resolveUri(u);
    if (!abs.isScheme('http') && !abs.isScheme('https')) continue;
    (isTouch ? touch : other).add(abs);
  }
  final seen = <String>{};
  return [...touch, ...other].where((u) => seen.add(u.toString())).toList();
}

/// İlk baytlara göre resim uzantısı; tanınan resim değilse (SVG, HTML) null.
String? imageExt(Uint8List b) {
  bool at(int i, List<int> sig) =>
      b.length >= i + sig.length && [for (var k = 0; k < sig.length; k++) b[i + k]].join(',') == sig.join(',');
  if (at(0, [0x89, 0x50, 0x4E, 0x47])) return 'png';
  if (at(0, [0, 0, 1, 0])) return 'ico';
  if (at(0, [0xFF, 0xD8, 0xFF])) return 'jpg';
  if (at(0, 'GIF8'.codeUnits)) return 'gif';
  if (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits)) return 'webp';
  return null;
}

/// Sitenin ikonunu bulur: sayfadaki <link rel=icon>, /favicon.ico, en son Google'ın ikon servisi.
class FaviconService {
  FaviconService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _timeout = Duration(seconds: 8);
  static const _maxBytes = 1024 * 1024;
  static const _headers = {'User-Agent': 'Mozilla/5.0'};

  Future<Favicon?> fetch(String website) async {
    final site = siteUri(website);
    if (site == null) return null;
    final candidates = <Uri>[];
    try {
      final page = await _client.get(site, headers: _headers).timeout(_timeout);
      if (page.statusCode == 200) candidates.addAll(iconLinks(page.body, site));
    } catch (_) {}
    candidates
      ..add(site.replace(path: '/favicon.ico', query: null, fragment: null))
      ..add(Uri.parse('https://www.google.com/s2/favicons?domain=${site.host}&sz=64'));
    for (final u in candidates) {
      try {
        final r = await _client.get(u, headers: _headers).timeout(_timeout);
        if (r.statusCode != 200 || r.bodyBytes.length > _maxBytes) continue;
        final ext = imageExt(r.bodyBytes);
        if (ext != null) return Favicon(r.bodyBytes, ext);
      } catch (_) {}
    }
    return null;
  }
}
