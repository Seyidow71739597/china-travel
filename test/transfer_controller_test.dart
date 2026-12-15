import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/transfer/transfer_core.dart';
import 'package:travel_planner/services/transfer/transfer_engine_io.dart';
import 'package:travel_planner/state/transfer_controller.dart';

import 'transfer_io_test.dart' show MemoryStore;

/// Synag telefony: wagtlaýyn bukja + ýatdaky sazlamalar.
Future<(TransferController, String, MemoryStore, List<String>)> device(String name,
    {int? freeBytes, void Function()? onReplaced}) async {
  final d = await Directory.systemTemp.createTemp('ctc_$name');
  addTearDown(() => d.delete(recursive: true));
  final docs = d.path.replaceAll('\\', '/');
  final store = MemoryStore();
  final calls = <String>[];
  final c = TransferController(
    engine: DeviceTransferEngine(docsDir: () async => docs, store: store, freeBytes: () async => freeBytes),
    appVersion: () async => '1.2.0',
    beforeSnapshot: () async => calls.add('flush'),
    afterReplace: () async {
      calls.add('reload');
      onReplaced?.call();
    },
  );
  return (c, docs, store, calls);
}

void put(String docs, String rel, List<int> b) =>
    (File('$docs/$rel')..parent.createSync(recursive: true)).writeAsBytesSync(b);

Future<void> until(bool Function() ok) async {
  for (var i = 0; i < 200 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  test('ugratmak we almak: QR → syn → tassyklama → çalyşmak → iki tarapda hem tamamlandy', () async {
    final (s, sd, ss, scalls) = await device('s');
    final (r, rd, rs, rcalls) = await device('r');
    put(sd, 'photos/1.jpg', List.filled(5000, 3));
    ss.values['places_v3'] = jsonEncode([
      {
        'id': 'a',
        'photos': ['$sd/photos/1.jpg']
      },
      {'id': 'b'},
    ]);
    rs.values['places_v3'] = jsonEncode([
      {'id': 'old'},
    ]);
    put(rd, 'photos/old.jpg', [1]);

    await s.startSend();
    expect(scalls, ['flush']); // surat almazdan öň ýazgylar diske ýazylýar
    expect(s.role, TransferRole.sender);
    expect(s.step, TransferStep.waiting);
    expect(TransferInvite.parse(s.code!), isNotNull);

    await r.receive(s.code!);
    expect(r.step, TransferStep.confirm);
    expect(r.incoming!.places, 2);
    expect(r.incoming!.photos, 1);
    expect(r.current!.places, 1);
    expect(File('$rd/photos/old.jpg').existsSync(), isTrue); // tassyklamazdan öň hiç zat pozulmaýar

    await r.confirm();
    expect(r.step, TransferStep.completed);
    expect(rcalls, ['flush', 'reload']);
    expect(File('$rd/photos/old.jpg').existsSync(), isFalse);
    expect(File('$rd/photos/1.jpg').existsSync(), isTrue);
    expect((r.done, r.total), (5000, 5000));
    await until(() => s.step == TransferStep.completed);
    expect(s.step, TransferStep.completed);
  });

  test('nädogry QR: hiç zat bolmaýar, düşnükli ýalňyşlyk', () async {
    final (r, _, rs, _) = await device('r');
    rs.values['locale'] = 'tk';
    await r.receive('https://example.com');
    expect(r.step, TransferStep.failed);
    expect(r.error, TransferError.invalidData);
    expect(rs.values, {'locale': 'tk'});
  });

  test('ýer ýetmese: tassyklamak sahypasyna geçilmeýär', () async {
    final (s, sd, _, _) = await device('s');
    final (r, _, _, _) = await device('r', freeBytes: 1000);
    put(sd, 'videos/v.mp4', List.filled(10000, 1));
    await s.startSend();
    await r.receive(s.code!);
    expect(r.step, TransferStep.failed);
    expect(r.error, TransferError.noSpace);
    await s.cancel();
  });

  test('ugradyjy ýatyrsa: kod indi işlemeýär; täzeden synanyşyp bolýar', () async {
    final (s, _, _, _) = await device('s');
    final (r, _, _, _) = await device('r');
    await s.startSend();
    final code = s.code!;
    await s.cancel();
    expect(s.step, TransferStep.idle);
    await r.receive(code);
    expect(r.step, TransferStep.failed);
    expect(r.error, anyOf(TransferError.unreachable, TransferError.expired));
    await r.cancel();
    expect(r.step, TransferStep.idle);
  });

  test('birikip bolmasa: sebäp aýratyn saklanýar, ugradyjynyň wersiýasy bulaşmaýar', () async {
    final (r, _, _, _) = await device('r');
    final srv = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = srv.port;
    await srv.close(); // port ýapyk: birikdirilmeýär
    await r
        .receive(TransferInvite(hosts: const ['127.0.0.1'], port: port, token: 't', app: '1.4.0', schema: 1).encode());
    expect(r.error, TransferError.unreachable);
    expect(r.errorDetail, contains('127.0.0.1'));
    expect(r.otherApp, '1.4.0');
    await r.cancel();
    expect(r.errorDetail, isNull);
  });
}
