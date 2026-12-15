import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/transfer/transfer_core.dart';
import 'package:travel_planner/services/transfer/transfer_io.dart';

/// Synag üçin ýatdaky sazlamalar (SharedPreferences ýerine).
class MemoryStore implements TransferStore {
  final values = <String, String>{};
  bool failNextWrite = false;

  @override
  Future<Map<String, String>> read() async => {
        for (final e in values.entries)
          if (isTransferKey(e.key)) e.key: e.value,
      };

  @override
  Future<void> replace(Map<String, String> v) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('disk doly');
    }
    values.removeWhere((k, _) => isTransferKey(k));
    values.addAll(v);
  }
}

/// Bir «telefon»: belgeler klasörü + ayarlar.
class Phone {
  Phone(this.dir, this.store);
  final Directory dir;
  final MemoryStore store;
  String get docs => dir.path.replaceAll('\\', '/');

  void put(String rel, List<int> bytes) {
    final f = File('$docs/$rel');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes);
  }

  Map<String, String> tree() => {
        for (final d in transferDirs)
          if (Directory('$docs/$d').existsSync())
            for (final f in Directory('$docs/$d').listSync(recursive: true).whereType<File>())
              f.path.replaceAll('\\', '/').substring(docs.length + 1): base64.encode(f.readAsBytesSync()),
      };
}

Future<Phone> phone(String name) async {
  final d = await Directory.systemTemp.createTemp('ct_$name');
  addTearDown(() => d.delete(recursive: true));
  return Phone(d, MemoryStore());
}

Future<(Phone, Phone)> pair() async {
  final a = await phone('a'), b = await phone('b');
  a.put('photos/p1.jpg', List.filled(3000, 7));
  a.put('videos/v1.mp4', List.generate(300000, (i) => i % 251));
  a.put('files/doc.pdf', utf8.encode('%PDF sender'));
  a.store.values
    ..['places_v3'] = jsonEncode([
      {
        'id': 'x',
        'photos': ['${a.docs}/photos/p1.jpg']
      },
    ])
    ..['library_v1'] = jsonEncode({
      'docs': [
        {'id': 'd', 'path': '${a.docs}/files/doc.pdf'},
      ],
    })
    ..['locale'] = 'ru'
    ..['leg_cache_v3'] = 'cache'; // geçmeýär
  b.put('photos/old.jpg', [1, 2, 3]);
  b.put('files/doc.pdf', utf8.encode('receiver old'));
  b.store.values
    ..['places_v3'] = jsonEncode([
      {'id': 'old'},
    ])
    ..['qa_v1'] = jsonEncode({'templates': []})
    ..['location_explained'] = '1';
  return (a, b);
}

Future<TransferSender> send(Phone a, {String app = '1.0.0', int schema = transferSchema}) =>
    TransferSender.start(docsDir: a.docs, store: a.store, app: app, schema: schema, hosts: const ['127.0.0.1']);

TransferReceiver recv(Phone b) => TransferReceiver(docsDir: b.docs, store: b.store);

void main() {
  test('doly geçiriş: faýllar we ýazgylar birmeňzeş; köne faýllar we ýazgylar aýrylýar; ýollar täzelenýär', () async {
    final (a, b) = await pair();
    final s = await send(a);
    expect(s.state.value.phase, SendPhase.waiting);
    final r = recv(b);
    final m = await r.connect(s.invite);
    expect(m.files, hasLength(3));
    expect(m.prefs.containsKey('leg_cache_v3'), isFalse);
    expect(b.tree().containsKey('photos/old.jpg'), isTrue); // QR okalanda hiç zat pozulmaýar

    var last = 0;
    await r.download(onProgress: (done, total) => last = done);
    expect(last, m.totalBytes);
    expect(b.tree().containsKey('photos/old.jpg'), isTrue); // göçürilenden soň hem entek pozulmaýar
    await r.apply();
    await r.acknowledge();

    expect(b.tree(), a.tree());
    final places = jsonDecode(b.store.values['places_v3']!) as List;
    expect(places.single['photos'], ['${b.docs}/photos/p1.jpg']);
    expect(b.store.values['locale'], 'ru');
    expect(b.store.values.containsKey('qa_v1'), isFalse); // ugradýanda ýok → aýrylýar
    expect(b.store.values['location_explained'], '1'); // telefona degişli galýar
    expect(Directory('${b.docs}/.transfer_in').existsSync(), isFalse);
    expect(Directory('${b.docs}/.transfer_backup').existsSync(), isFalse);

    expect(s.state.value.phase, SendPhase.completed);
    // sessiýa gutardy: açar indi işlemeýär
    await expectLater(recv(b).connect(s.invite), throwsA(isA<TransferException>()));
  });

  test('birikip bolmasa synanyşylan salgylar we sebäbi aýdylýar', () async {
    final (a, b) = await pair();
    final s = await send(a);
    final port = s.invite.port;
    await s.close(); // serwer ýapyk: birikdirilmeýär
    final inv = TransferInvite(hosts: const ['127.0.0.1'], port: port, token: 'x', app: '1.0.0', schema: 1);
    await expectLater(
        recv(b).connect(inv),
        throwsA(isA<TransferException>()
            .having((e) => e.code, 'code', TransferError.unreachable)
            .having((e) => e.detail, 'detail', contains('127.0.0.1'))));
  });

  test('nädogry açar: birikdirilmeýär', () async {
    final (a, b) = await pair();
    final s = await send(a);
    final bad = TransferInvite(hosts: s.invite.hosts, port: s.invite.port, token: 'wrong', app: '1.0.0', schema: 1);
    await expectLater(
        recv(b).connect(bad), throwsA(isA<TransferException>().having((e) => e.code, 'code', TransferError.auth)));
    await s.close();
  });

  test('bitewilik bozulsa: alýan telefonyň maglumatlary üýtgemeýär, ugradýan şowsuzlygy görýär', () async {
    final (a, b) = await pair();
    final before = (b.tree(), Map.of(b.store.values));
    final s = await send(a);
    final r = recv(b);
    await r.connect(s.invite);
    a.put('videos/v1.mp4', List.filled(300000, 1)); // surat alnandan soň üýtgedi
    await expectLater(
        r.download(), throwsA(isA<TransferException>().having((e) => e.code, 'code', TransferError.integrity)));
    expect(b.tree(), before.$1);
    expect(b.store.values, before.$2);
    await r.reportFailure(TransferError.integrity);
    expect(s.state.value.phase, SendPhase.failed);
  });

  test('kesilen göçürme dowam edýär: ýarym faýl täzeden göçürilmeýär', () async {
    final (a, b) = await pair();
    final s = await send(a);
    final r = recv(b);
    await r.connect(s.invite);
    // öňki synanyşykdan galan ýarym wideo
    final part = File('${b.docs}/.transfer_in/videos/v1.mp4.part')..parent.createSync(recursive: true);
    part.writeAsBytesSync(File('${a.docs}/videos/v1.mp4').readAsBytesSync().sublist(0, 200000));
    await r.download();
    expect(s.state.value.sentBytes, lessThan(r.manifest!.totalBytes - 150000));
    await r.apply();
    expect(b.tree(), a.tree());
    await s.close();
  });

  test('çalyşmak şowsuz bolsa köne maglumat dikeldilýär', () async {
    final (a, b) = await pair();
    final before = (b.tree(), Map.of(b.store.values));
    final s = await send(a);
    final r = recv(b);
    await r.connect(s.invite);
    await r.download();
    b.store.failNextWrite = true;
    await expectLater(r.apply(), throwsA(isA<TransferException>()));
    expect(b.tree(), before.$1);
    expect(b.store.values, before.$2);
    await s.close();
  });

  test('programma çalyşmanyň ortasynda ýapylsa, açylanda köne maglumat dikeldilýär', () async {
    final (a, b) = await pair();
    final before = (b.tree(), Map.of(b.store.values));
    final s = await send(a);
    final r = recv(b);
    await r.connect(s.invite);
    await r.download();
    await r.apply(crashAfterReplace: true); // synag: tassyklamazdan öň «ýapyldy»
    expect(b.tree(), isNot(before.$1));
    expect(await TransferReceiver.recover(docsDir: b.docs, store: b.store), isTrue);
    expect(b.tree(), before.$1);
    expect(b.store.values, before.$2);
    expect(await TransferReceiver.recover(docsDir: b.docs, store: b.store), isFalse);
    await s.close();
  });

  test('shema deň däl: hiç zat göçürilmeýär', () async {
    final (a, b) = await pair();
    final s = await send(a, schema: transferSchema + 1);
    final r = recv(b);
    await expectLater(r.connect(s.invite),
        throwsA(isA<TransferException>().having((e) => e.code, 'code', TransferError.updateReceiver)));
    expect(Directory('${b.docs}/.transfer_in').existsSync(), isFalse);
    await s.close();
  });
}
