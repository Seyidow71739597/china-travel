import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/transfer/transfer_core.dart';

void main() {
  test('çakylyk: QR teksti diňe sessiýa maglumaty; dogry okalýar, nädogry null', () {
    const inv = TransferInvite(hosts: ['192.168.1.5', '10.0.0.2'], port: 4321, token: 'abc', app: '1.2.0', schema: 3);
    final code = inv.encode();
    expect(code.startsWith('ctx1:'), isTrue);
    final back = TransferInvite.parse(code)!;
    expect(back.hosts, ['192.168.1.5', '10.0.0.2']);
    expect((back.port, back.token, back.app, back.schema), (4321, 'abc', '1.2.0', 3));
    expect(TransferInvite.parse('https://example.com'), isNull);
    expect(TransferInvite.parse('ctx1:@@@'), isNull);
  });

  test('QR salgylary: VPN we mobil internet aýrylýar, Wi-Fi / hotspot öňde', () {
    expect(
        pickHosts(const [
          ('tun0', '172.19.0.1'),
          ('rmnet_data0', '10.45.3.7'),
          ('ccmni1', '10.12.0.4'),
          ('ap0', '192.168.43.1'),
          ('wlan0', '192.168.1.20'),
          ('lo', '127.0.0.1'),
        ]),
        ['192.168.43.1', '192.168.1.20']);
    // tanalmaýan interfeýs galýar, LAN-dan soň
    expect(pickHosts(const [('xyz0', '10.9.9.9'), ('tun0', '172.19.0.1'), ('eth9', '10.0.0.5')]),
        ['10.0.0.5', '10.9.9.9']);
    // diňe VPN bar: hemmesi galýar (bolmasa QR boş bolar)
    expect(pickHosts(const [('tun0', '172.19.0.1')]), ['172.19.0.1']);
  });

  test('ýollar: programmanyň bukjasy göçürilýär (JSON içinde), beýleki tekst üýtgemeýär', () {
    const a = '/data/user/0/app/app_flutter';
    const b = '/data/user/10/app/app_flutter';
    final raw = jsonEncode({
      'docs': [
        {'path': '$a/files/1.pdf', 'thumbPath': '$a/thumbs/x.png', 'title': 'a/files'},
      ],
      'photos': ['$a/photos/1.jpg', '/sdcard/other.jpg'],
    });
    final portable = toPortable(raw, a);
    expect(portable, contains('@app/files/1.pdf'));
    expect(portable, isNot(contains(a)));
    expect(portableRefs(portable), {'files/1.pdf', 'thumbs/x.png', 'photos/1.jpg'});
    final local = fromPortable(portable, b);
    final j = jsonDecode(local) as Map<String, dynamic>;
    expect(j['docs'][0]['path'], '$b/files/1.pdf');
    expect(j['docs'][0]['title'], 'a/files');
    expect(j['photos'][1], '/sdcard/other.jpg');
    expect(toPortable('tk', a), 'tk');
  });

  test('açarlar: ulanyjy maglumaty geçýär; täzelenme, keş, rugsat bellikleri geçmeýär', () {
    for (final k in ['places_v3', 'plan_v3', 'trip_v1', 'library_v1', 'qa_v1', 'proc_v1', 'qa_v1_corrupt', 'locale']) {
      expect(isTransferKey(k), isTrue, reason: k);
    }
    for (final k in ['leg_cache_v3', 'location_explained', 'update_pending', 'update_dismissed', 'x']) {
      expect(isTransferKey(k), isFalse, reason: k);
    }
  });

  test('gabat gelmek: shema deň bolmasa haýsy telefonyň täzelenmelidigi', () {
    expect(compatibility(localSchema: 3, remoteSchema: 3), Compat.ok);
    expect(compatibility(localSchema: 3, remoteSchema: 2), Compat.updateSender);
    expect(compatibility(localSchema: 2, remoteSchema: 3), Compat.updateReceiver);
  });

  test('subutnama: şol bir açar we nonce → şol bir netije; başga açar → başga', () {
    expect(proof('t', 'n'), proof('t', 'n'));
    expect(proof('t', 'n') == proof('u', 'n'), isFalse);
    expect(proof('t', 'n') == proof('t', 'm'), isFalse);
  });

  test('manifest: JSON arkaly gidip gelýär; jemi ululyk; jemleme sanlary', () {
    final m = TransferManifest(
      app: '1.2.0',
      schema: 3,
      prefs: {
        'places_v3': jsonEncode([{}, {}]),
        'library_v1': jsonEncode({
          'docs': [{}]
        }),
        'qa_v1': jsonEncode({
          'templates': [{}, {}, {}],
          'visits': [{}]
        }),
        'proc_v1': jsonEncode({
          'projects': [{}],
          'suppliers': [{}, {}]
        }),
      },
      files: const [
        TransferFile(path: 'photos/1.jpg', size: 10, sha256: 'aa'),
        TransferFile(path: 'videos/v.mp4', size: 1000, sha256: 'bb'),
        TransferFile(path: 'files/1.pdf', size: 5, sha256: 'cc'),
      ],
    );
    final back = TransferManifest.fromJson(jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>);
    expect(back.totalBytes, 1015);
    expect(back.files[1].path, 'videos/v.mp4');
    final s = TransferSummary.of(back.prefs, back.files);
    expect((s.places, s.documents, s.questions, s.visits, s.projects, s.suppliers), (2, 1, 3, 1, 1, 2));
    expect((s.photos, s.videos, s.files, s.bytes), (1, 1, 3, 1015));
  });

  test('ýol howpsuzlygy: diňe rugsat berlen bukjalar, ýokary çykmak ýok', () {
    expect(isSafeRelPath('photos/1.jpg'), isTrue);
    expect(isSafeRelPath('videos/ab/c.mp4'), isTrue);
    expect(isSafeRelPath('../x'), isFalse);
    expect(isSafeRelPath('photos/../../x'), isFalse);
    expect(isSafeRelPath('/etc/passwd'), isFalse);
    expect(isSafeRelPath('shared_prefs/x.xml'), isFalse);
  });
}
