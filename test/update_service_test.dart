import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_planner/services/update_service.dart';

http.Client _gh(int code, Map<String, dynamic>? body, {List<Uri>? seen}) => MockClient((req) async {
      seen?.add(req.url);
      return http.Response.bytes(utf8.encode(jsonEncode(body ?? {})), code);
    });

Map<String, dynamic> _release(String tag, {bool apk = true}) => {
      'tag_name': tag,
      'body': '## tk\n- Täze zat\n\n## ru\n- Новое',
      'assets': [
        {'name': 'notes.txt', 'browser_download_url': 'https://x/notes.txt'},
        if (apk) {'name': 'china-travel-$tag.apk', 'browser_download_url': 'https://x/app.apk'},
      ],
    };

void main() {
  test('sürümler sayısal karşılaştırılır; v ve +build atılır', () {
    expect(compareVersions('v1.0.10', '1.0.9'), greaterThan(0));
    expect(compareVersions('1.0.0+3', 'v1.0.0'), 0);
    expect(compareVersions('1.2', '1.2.1'), lessThan(0));
  });

  test('notlar: seçili dilin bölümü, yoksa tüm metin', () {
    const body = '## tk\n- A\n## ru\n- Б';
    expect(notesFor(body, 'ru'), '- Б');
    expect(notesFor(body, 'tk'), '- A');
    expect(notesFor('  - Yalnyz  ', 'ru'), '- Yalnyz');
  });

  test('yeni sürüm + apk → available', () async {
    final seen = <Uri>[];
    final r = await UpdateService(client: _gh(200, _release('v1.1.0'), seen: seen)).check('1.0.0');
    expect(r.status, UpdateStatus.available);
    expect(r.info!.version, '1.1.0');
    expect(r.info!.apkUrl, 'https://x/app.apk');
    expect(r.info!.notes, contains('Täze zat'));
    expect(seen.single.toString(),
        'https://api.github.com/repos/Seyidow71739597/china-travel-releases/releases/latest');
  });

  test('aynı ya da eski sürüm → upToDate', () async {
    expect((await UpdateService(client: _gh(200, _release('v1.0.0'))).check('1.0.0')).status, UpdateStatus.upToDate);
    expect((await UpdateService(client: _gh(200, _release('v0.9.0'))).check('1.0.0')).status, UpdateStatus.upToDate);
  });

  test('apk yok, 404 ya da ağ hatası → error', () async {
    expect((await UpdateService(client: _gh(200, _release('v2.0.0', apk: false))).check('1.0.0')).status,
        UpdateStatus.error);
    expect((await UpdateService(client: _gh(404, null)).check('1.0.0')).status, UpdateStatus.error);
    final broken = MockClient((_) async => throw http.ClientException('offline'));
    expect((await UpdateService(client: broken).check('1.0.0')).status, UpdateStatus.error);
  });
}
