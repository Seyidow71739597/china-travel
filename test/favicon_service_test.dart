import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_planner/services/favicon_service.dart';

final _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3]);
final _ico = Uint8List.fromList([0, 0, 1, 0, 1, 0, 16, 16]);

/// Adres → cevap; listede olmayan adres 404.
http.Client _web(Map<String, http.Response Function()> pages, {List<String>? seen}) => MockClient((r) async {
      seen?.add(r.url.toString());
      final f = pages[r.url.toString()];
      return f == null ? http.Response('', 404) : f();
    });

http.Response _html(String body) => http.Response(body, 200, headers: {'content-type': 'text/html'});

void main() {
  test('site adresi düzeltilir: şemasız adrese https eklenir', () {
    expect(siteUri('ccgrass.com').toString(), 'https://ccgrass.com');
    expect(siteUri(' http://x.cn/a ').toString(), 'http://x.cn/a');
    expect(siteUri(''), isNull);
    expect(siteUri('   '), isNull);
    expect(siteUri('not a site'), isNull);
  });

  test('sayfadaki ikon bağlantıları: önce apple-touch-icon, göreli adres çözülür, SVG atlanır', () {
    const html = '''<html><head>
      <link href="/img/fav.png" rel="icon" type="image/png">
      <LINK rel='shortcut icon' href='favicon.ico'>
      <link rel="icon" href="/logo.svg" type="image/svg+xml">
      <link rel="stylesheet" href="/a.css">
      <link rel="apple-touch-icon" sizes="180x180" href="https://cdn.x.cn/t.png">
    </head></html>''';
    final links = iconLinks(html, Uri.parse('https://x.cn/en/index.html'));
    expect(links.map((u) => u.toString()).join(' '),
        'https://cdn.x.cn/t.png https://x.cn/img/fav.png https://x.cn/en/favicon.ico');
  });

  test('resim türü ilk baytlardan anlaşılır', () {
    expect(imageExt(_png), 'png');
    expect(imageExt(_ico), 'ico');
    expect(imageExt(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), 'jpg');
    expect(imageExt(Uint8List.fromList('GIF89a..'.codeUnits)), 'gif');
    expect(imageExt(Uint8List.fromList('RIFF\x00\x00\x00\x00WEBP'.codeUnits)), 'webp');
    expect(imageExt(Uint8List.fromList('<svg xmlns'.codeUnits)), isNull);
    expect(imageExt(Uint8List(0)), isNull);
  });

  test('sayfada ikon varsa o indirilir', () async {
    final s = FaviconService(
        client: _web({
      'https://x.cn': () => _html('<link rel="icon" href="/i.png">'),
      'https://x.cn/i.png': () => http.Response.bytes(_png, 200),
    }));
    final f = await s.fetch('x.cn');
    expect(f!.ext, 'png');
    expect(f.bytes, _png);
  });

  test('sayfada ikon yoksa /favicon.ico', () async {
    final s = FaviconService(
        client: _web({
      'https://x.cn': () => _html('<html></html>'),
      'https://x.cn/favicon.ico': () => http.Response.bytes(_ico, 200),
    }));
    expect((await s.fetch('https://x.cn'))!.ext, 'ico');
  });

  test('resim olmayan cevap atlanır; en son Google ikon servisi', () async {
    final seen = <String>[];
    final s = FaviconService(
        client: _web({
      'https://x.cn': () => _html('<link rel="icon" href="/i.png">'),
      'https://x.cn/i.png': () => _html('<h1>not found</h1>'),
      'https://www.google.com/s2/favicons?domain=x.cn&sz=64': () => http.Response.bytes(_png, 200),
    }, seen: seen));
    expect((await s.fetch('x.cn'))!.ext, 'png');
    expect(seen.last, contains('google.com/s2/favicons'));
  });

  test('hiçbiri olmazsa ya da ağ hatası olursa null', () async {
    expect(await FaviconService(client: _web({})).fetch('x.cn'), isNull);
    final broken = FaviconService(client: MockClient((_) async => throw http.ClientException('offline')));
    expect(await broken.fetch('x.cn'), isNull);
    expect(await FaviconService(client: _web({})).fetch(''), isNull);
  });
}
