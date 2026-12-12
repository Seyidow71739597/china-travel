import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';

import 'proc_screen_test.dart' show FakeLocation, FakePhotos;
import 'proc_word_test.dart' show FakeExport;
import 'qa_screen_test.dart' show tapKey;

Future<(AppController, FakeExport)> setup() async {
  SharedPreferences.setMockInitialValues({});
  final ex = FakeExport();
  final c = AppController(
      apiKey: '', location: FakeLocation(), reachability: () async => true, photos: FakePhotos(), export: ex);
  await c.load();
  Future<void> add(String name, String text) async {
    final b = Uint8List.fromList(utf8.encode(text));
    await c.library.addGenerated(fileName: name, path: await ex.writeAppFile(b, name.split('.').last), size: b.length);
  }

  await add('Hasabat.pdf', 'pdf-1');
  await add('Hasabat.pdf', 'pdf-2');
  await add('Deňeşdirme.xlsx', 'xlsx');
  return (c, ex);
}

void main() {
  test('resminama faýllara ýüklenýär: ady, MIME we baýtlar', () async {
    final (c, ex) = await setup();
    final d = c.library.docs.firstWhere((d) => d.ext == 'xlsx');
    expect(await c.downloadDocument(d), isTrue);
    expect(utf8.decode(ex.savedBytes['Deňeşdirme.xlsx']!), 'xlsx');
    expect(ex.savedMime['Deňeşdirme.xlsx'], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  });

  test('ählisi ZIP: her resminama bir gezek, şol bir at gaýtalanmaýar', () async {
    final (c, ex) = await setup();
    expect(await c.downloadLibraryZip(), isTrue);
    final zip = ZipDecoder().decodeBytes(ex.savedBytes['Kitaphana.zip']!);
    expect(zip.files.map((f) => f.name).toSet(), {'Hasabat.pdf', 'Hasabat (2).pdf', 'Deňeşdirme.xlsx'});
    expect(ex.savedMime['Kitaphana.zip'], 'application/zip');
  });

  testWidgets('Kitaphana: resminamanyň sahypasynda «Faýllara ýükle», menýuda «Ählisini ýükle»', (t) async {
    final (c, ex) = await setup();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('tab-library')));
    await t.pumpAndSettle();
    await tapKey(t, 'lib-download-all');
    expect(ex.saved, ['Kitaphana.zip']);
    expect(find.text('Saklandy'), findsOneWidget);
    await t.tap(find.text('Deňeşdirme').first);
    await t.pumpAndSettle();
    await tapKey(t, 'doc-download');
    expect(ex.saved.last, 'Deňeşdirme.xlsx');
  });
}
