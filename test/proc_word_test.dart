import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/docx/questionnaire_docx.dart';
import 'package:travel_planner/services/export_service.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'proc_screen_test.dart' show FakeLocation, FakePhotos, openProc, tapKey;
import 'questionnaire_docx_test.dart' show labels;

class FakeExport implements ExportService {
  final written = <String, Uint8List>{};
  final saved = <String>[];
  var n = 0;
  @override
  Future<String> writeAppFile(Uint8List bytes, String ext) async {
    final p = '/files/${n++}.$ext';
    written[p] = bytes;
    return p;
  }

  @override
  Future<Uint8List?> read(String path) async => written[path];

  @override
  Future<bool> saveAs(String fileName, Uint8List bytes, String mimeType) async {
    saved.add(fileName);
    savedBytes[fileName] = bytes;
    savedMime[fileName] = mimeType;
    return true;
  }

  final savedBytes = <String, Uint8List>{};
  final savedMime = <String, String>{};
}

Future<(AppController, FakeExport, ProductionLine, Supplier)> setup({bool publish = true}) async {
  SharedPreferences.setMockInitialValues({});
  final ex = FakeExport();
  final c = AppController(
      apiKey: '', location: FakeLocation(), reachability: () async => true, photos: FakePhotos(), export: ex);
  await c.load();
  final pc = c.procurement;
  final p = (await pc.createProject(name: 'Zawod', refNo: 'PRJ-1'))!;
  final l = (await pc.createLine(projectId: p.id, name: 'Ýüplik'))!;
  final s = (await pc.createSupplier(const SupplierDetails(name: 'Zhejiang Tuft', nameZh: '浙江簇绒')))!;
  await pc.addCandidate(l.id, s.id);
  final q = (await c.qa.createTemplate(title: 'Kuwwaty', type: AnswerType.number, unit: 't/aý'))!;
  await pc.addToForm(l.id, [q.id]);
  if (publish) await pc.publishForm(l.id);
  return (c, ex, l, s);
}

void main() {
  test('Word: güncel sürümle üretilir, Kitaphana\'ya eklenir, gönderim kaydedilir', () async {
    final (c, ex, l, s) = await setup();
    final r = (await c.makeQuestionnaireWord(l.id, s.id, labels, fileName: 'Soragnama: Zhejiang/Tuft v1'))!;
    expect(r.doc.originalFileName, 'Soragnama_ Zhejiang_Tuft v1.docx');
    expect((r.doc.ext, r.doc.size), ('docx', r.bytes.length));
    expect(c.library.docs.single.id, r.doc.id);
    expect(ex.written[r.doc.path], r.bytes);
    final issue = c.procurement.lastIssue(l.id, s.id)!;
    expect((issue.versionNo, issue.documentId), (1, r.doc.id));
    final props = readQuestionnaireProps(r.bytes);
    expect((props['ct.lineId'], props['ct.supplierId'], props['ct.version'], props['ct.issueId']),
        (l.id, s.id, '1', issue.id));

    expect(await c.saveFileAs('a.docx', r.bytes, docxMime), isTrue);
    expect(ex.saved, ['a.docx']);
  });

  test('Word: tassyklanan wersiýa ýok bolsa taýýarlanmaýar', () async {
    final (c, _, l, s) = await setup(publish: false);
    expect(await c.makeQuestionnaireWord(l.id, s.id, labels, fileName: 'x'), isNull);
    expect(c.library.docs, isEmpty);
  });

  testWidgets('soragnamada üpjünçä Word: garalama bar bolsa sorag, taýýar penjiresi, telefona sakla', (t) async {
    final (c, ex, l, s) = await setup();
    final x = (await c.qa.createTemplate(title: 'Kepillik', type: AnswerType.shortText))!;
    await c.procurement.addToForm(l.id, [x.id]); // 2-nji wersiýanyň garalamasy
    await openProc(t, c);
    await tapKey(t, 'proc-project-${l.projectId}');
    await tapKey(t, 'line-${l.id}');
    await tapKey(t, 'line-form');

    await tapKey(t, 'fw-${s.id}');
    expect(find.textContaining('Garalama entek tassyklanmadyk'), findsOneWidget);
    await tapKey(t, 'fw-use-current');
    expect(c.procurement.lastIssue(l.id, s.id)!.versionNo, 1);
    expect(find.textContaining('Kitaphana goşuldy'), findsOneWidget);
    await tapKey(t, 'fw-save');
    expect(ex.saved.single, endsWith('.docx'));
    expect(find.textContaining('Word: 1-nji wersiýa'), findsOneWidget);

    await tapKey(t, 'fw-${s.id}');
    await tapKey(t, 'fw-publish');
    expect(c.procurement.currentVersion(l.id)!.no, 2);
    expect(c.procurement.lastIssue(l.id, s.id)!.versionNo, 2);
    await tapKey(t, 'fw-close');
    expect(c.library.docs.length, 2);
  });
}
