import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/services/transfer/transfer_core.dart';
import 'package:travel_planner/services/transfer/transfer_engine_io.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/state/transfer_controller.dart';
import 'package:travel_planner/ui/settings/settings_screen.dart';
import 'package:travel_planner/ui/settings/transfer_screen.dart';

import 'proc_screen_test.dart' show FakeLocation, FakePhotos;
import 'setup_test.dart' show pumpApp;
import 'transfer_io_test.dart' show MemoryStore;

Future<String> tempDocs(String name) async {
  final d = await Directory.systemTemp.createTemp('cts_$name');
  addTearDown(() => d.delete(recursive: true));
  return d.path.replaceAll('\\', '/');
}

Future<AppController> app(String docs) async {
  SharedPreferences.setMockInitialValues({});
  final c = AppController(
    apiKey: '',
    location: FakeLocation(),
    reachability: () async => true,
    photos: FakePhotos(),
    appVersion: () async => '1.2.0',
    transferEngine:
        DeviceTransferEngine(docsDir: () async => docs, store: PrefsTransferStore(), freeBytes: () async => null),
  );
  await c.load();
  return c;
}

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pump();
}

/// Hakyky giriş-çykyş (HTTP, faýllar) garaşylýar.
Future<void> real(WidgetTester t, bool Function() ok) async {
  await t.runAsync(() async {
    for (var i = 0; i < 300 && !ok(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  });
  await t.pump();
}

void main() {
  // widget synaglary HttpClient-i galp edýär; bu ýerde hakyky ýerli birikme gerek
  setUp(() => HttpOverrides.global = null);

  testWidgets('Sazlamalar: doly geçirmek; bir taraplaýyn çalyşmak düşündirilýär', (t) async {
    final c = (await t.runAsync(() async => app(await tempDocs('a'))))!;
    await pumpApp(t, c, const SettingsScreen());
    await tapKey(t, 'settings-transfer');
    await t.pumpAndSettle();
    expect(find.text('Doly geçirmek'), findsWidgets);
    expect(find.textContaining('bir taraplaýyn çalyşmak'), findsOneWidget);
    expect(find.byKey(const ValueKey('tr-send')), findsOneWidget);
    expect(find.byKey(const ValueKey('tr-receive')), findsOneWidget);
  });

  testWidgets('ugratmak: QR görkezilýär; ýatyrylanda başa dolanýar', (t) async {
    final c = (await t.runAsync(() async => app(await tempDocs('a'))))!;
    await pumpApp(t, c, const TransferScreen());
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('tr-send')));
    });
    await real(t, () => c.transfer.step == TransferStep.waiting);
    await t.pump();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('QR kody okadyň'), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('tr-cancel')));
    });
    await real(t, () => c.transfer.step == TransferStep.idle);
    await t.pump();
    expect(find.byType(QrImageView), findsNothing);
    expect(find.byKey(const ValueKey('tr-send')), findsOneWidget);
  });

  testWidgets('almak: syn (häzirki we täze), tassyklamak, ösüş, tamamlandy', (t) async {
    final sd = (await t.runAsync(() => tempDocs('s')))!;
    final sStore = MemoryStore();
    File('$sd/photos/1.jpg')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(List.filled(4000, 2));
    sStore.values['places_v3'] = jsonEncode([
      {
        'id': 'a',
        'name': 'Zawod',
        'lat': 30.0,
        'lng': 120.0,
        'category': 'factory',
        'photos': ['$sd/photos/1.jpg']
      },
    ]);
    final sender = TransferController(
      engine: DeviceTransferEngine(docsDir: () async => sd, store: sStore),
      appVersion: () async => '1.2.0',
      beforeSnapshot: () async {},
      afterReplace: () async {},
    );
    final c = (await t.runAsync(() async => app(await tempDocs('r'))))!;
    await pumpApp(t, c, const TransferScreen());
    await t.runAsync(() async {
      await sender.startSend();
      await c.transfer.receive(sender.code!);
    });
    await t.pump();
    expect(find.text('Maglumatlary çalyşmalymy?'), findsOneWidget);
    expect(find.byKey(const ValueKey('tr-row-places')), findsOneWidget);
    expect(find.byKey(const ValueKey('tr-row-photos')), findsOneWidget);
    expect(find.textContaining('pozulyp'), findsOneWidget);

    await t.scrollUntilVisible(find.byKey(const ValueKey('tr-confirm')), 200);
    await t.pump();
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('tr-confirm')));
    });
    await real(t, () => c.transfer.step == TransferStep.completed);
    await t.pump();
    expect(find.text('Geçirmek tamamlandy'), findsOneWidget);
    expect(c.places.map((p) => p.id), ['a']);
    await real(t, () => sender.step == TransferStep.completed);
    expect(sender.step, TransferStep.completed);
    await t.scrollUntilVisible(find.byKey(const ValueKey('tr-done')), 200);
    await t.tap(find.byKey(const ValueKey('tr-done')));
    await t.pump();
    expect(c.transfer.step, TransferStep.idle);
  });

  testWidgets('nädogry QR: düşnükli ýalňyşlyk, maglumatlar üýtgemedi', (t) async {
    final c = (await t.runAsync(() async => app(await tempDocs('r'))))!;
    await pumpApp(t, c, const TransferScreen());
    await t.runAsync(() => c.transfer.receive('salam'));
    await t.pump();
    expect(find.text('Geçirmek şowsuz'), findsOneWidget);
    expect(find.textContaining('China Travel geçirmesi däl'), findsOneWidget);
    expect(find.textContaining('öňki maglumatlary üýtgemedi'), findsOneWidget);
  });

  testWidgets('birikip bolmasa: VPN / Wi-Fi maslahaty we synanyşylan salgylar görkezilýär', (t) async {
    final c = (await t.runAsync(() async => app(await tempDocs('r'))))!;
    await pumpApp(t, c, const TransferScreen());
    final port = (await t.runAsync(() async {
      final srv = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final p = srv.port;
      await srv.close();
      return p;
    }))!;
    await t.runAsync(() => c.transfer
        .receive(TransferInvite(hosts: const ['127.0.0.1'], port: port, token: 't', app: '1.2.0', schema: 1).encode()));
    await t.pump();
    expect(find.text('Geçirmek şowsuz'), findsOneWidget);
    expect(find.textContaining('VPN'), findsOneWidget);
    expect(find.textContaining('127.0.0.1 —'), findsOneWidget);
  });
}
