import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/answer_import.dart';
import 'package:travel_planner/services/file_service.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'answer_import_test.dart' show fill, ph;
import 'proc_screen_test.dart' show FakeLocation, FakePhotos, openProc, tapKey;
import 'proc_word_test.dart' show FakeExport;
import 'questionnaire_docx_test.dart' show labels;

class FakeFiles implements FileService {
  FakeFiles(this.ex);
  final FakeExport ex;
  Uint8List? next;
  String name = 'jogap.docx';
  final deleted = <String>[];
  @override
  Future<List<PickedDoc>> pick() async {
    final b = next;
    if (b == null) return const [];
    final path = await ex.writeAppFile(b, name.split('.').last);
    return [PickedDoc(name: name, ext: name.split('.').last, size: b.length, path: path)];
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

typedef Env = ({AppController c, FakeExport ex, FakeFiles files, ProductionLine l, Supplier a, Supplier b});

Future<Env> setup() async {
  SharedPreferences.setMockInitialValues({});
  final ex = FakeExport();
  final files = FakeFiles(ex);
  final c = AppController(
      apiKey: '',
      location: FakeLocation(),
      reachability: () async => true,
      photos: FakePhotos(),
      export: ex,
      files: files);
  await c.load();
  final pc = c.procurement;
  final p = (await pc.createProject(name: 'Zawod'))!;
  final l = (await pc.createLine(projectId: p.id, name: 'Ýüplik'))!;
  final a = (await pc.createSupplier(const SupplierDetails(name: 'Zhejiang Tuft')))!;
  final b = (await pc.createSupplier(const SupplierDetails(name: 'Anhui Yarn')))!;
  await pc.addCandidate(l.id, a.id);
  await pc.addCandidate(l.id, b.id);
  final q1 = (await c.qa.createTemplate(title: 'Kuwwaty', type: AnswerType.number, unit: 't/aý'))!;
  final q2 = (await c.qa.createTemplate(title: 'Kepillik', type: AnswerType.shortText))!;
  await pc.addToForm(l.id, [q1.id, q2.id]);
  await pc.publishForm(l.id);
  return (c: c, ex: ex, files: files, l: l, a: a, b: b);
}

/// Üpjünçä Word taýýarlap, ony «doldurýar».
Future<Uint8List> filledFor(Env e, Supplier s, List<String> answers) async {
  final r = (await e.c.makeQuestionnaireWord(e.l.id, s.id, labels, fileName: 'f'))!;
  final qs = e.c.procurement.currentVersion(e.l.id)!.questions;
  return fill(r.bytes, {for (final (i, q) in qs.indexed) 'ct:q:${q.id}': [answers[i]]});
}

void main() {
  test('import: barlag taýýarlanýar, tassyklanýança hiç zat saklanmaýar; tassyklanýar', () async {
    final e = await setup();
    e.files.next = await filledFor(e, e.a, ['500 t/aý', '2 ýyl']);
    final docsBefore = e.c.library.docs.length;
    final imp = (await e.c.pickAnswerDocx(e.l.id, e.a.id, placeholders: ph))!;
    expect(imp.problem, isNull);
    expect((imp.versionNo, imp.byRefs, imp.noProps), (1, false, false));
    expect(imp.items.map((i) => i.kind), [ReviewKind.matched, ReviewKind.matched]);
    expect(e.c.procurement.answers(e.l.id, e.a.id, 1), isEmpty);
    expect(e.c.library.docs.length, docsBefore);

    final chosen = {for (final i in imp.items) i.question!.id: i.incoming!};
    expect(await e.c.confirmAnswerImport(imp, chosen), 2);
    final ans = e.c.procurement.answers(e.l.id, e.a.id, 1);
    expect(ans.values.map((a) => a.value), [const NumberValue(500, 't/aý'), const TextValue('2 ýyl')]);
    final doc = e.c.library.docs.last;
    expect(doc.originalFileName, 'jogap.docx');
    expect(e.c.procurement.submissionOf(e.l.id, e.a.id, 1)!.documentIds, [doc.id]);
  });

  test('başga üpjünçiniň faýly kabul edilmeýär; göçürme pozulýar', () async {
    final e = await setup();
    e.files.next = await filledFor(e, e.b, ['1', '2']);
    final imp = (await e.c.pickAnswerDocx(e.l.id, e.a.id, placeholders: ph))!;
    expect((imp.problem, imp.otherSupplierName), (ImportProblem.otherSupplier, 'Anhui Yarn'));
    expect(e.files.deleted, hasLength(1));
    expect(e.c.procurement.answers(e.l.id, e.a.id, 1), isEmpty);
  });

  test('Word däl ýa-da zaýalanan faýl: ýalňyşlyk, ýykylmaýar; ýatyrylsa göçürme pozulýar', () async {
    final e = await setup();
    e.files
      ..next = Uint8List.fromList([1, 2, 3])
      ..name = 'jogap.pdf';
    expect((await e.c.pickAnswerDocx(e.l.id, e.a.id, placeholders: ph))!.problem, ImportProblem.notDocx);
    e.files.name = 'jogap.docx';
    expect((await e.c.pickAnswerDocx(e.l.id, e.a.id, placeholders: ph))!.problem, ImportProblem.unreadable);
    expect(e.files.deleted, hasLength(2));

    e.files.next = null;
    expect(await e.c.pickAnswerDocx(e.l.id, e.a.id, placeholders: ph), isNull); // saýlanmady

    e.files.next = await filledFor(e, e.a, ['1', '2']);
    final imp = (await e.c.pickAnswerDocx(e.l.id, e.a.id, placeholders: ph))!;
    await e.c.discardAnswerImport(imp);
    expect(e.files.deleted, hasLength(3));
  });

  Future<void> openForm(WidgetTester t, Env e) async {
    await openProc(t, e.c);
    await tapKey(t, 'proc-project-${e.l.projectId}');
    await tapKey(t, 'line-${e.l.id}');
    await tapKey(t, 'line-form');
  }

  testWidgets('jogaby al: barlag ekrany, öňki/täze saýlamak, tassyklamak; sanaw kartda', (t) async {
    final e = await setup();
    final qs = e.c.procurement.currentVersion(e.l.id)!.questions;
    await e.c.procurement.applyAnswers(e.l.id, e.a.id, 1, {qs[1].id: const QuestionAnswer(value: TextValue('1 ýyl'))});
    e.files.next = await filledFor(e, e.a, ['500 t/aý', '2 ýyl']);
    await openForm(t, e);
    expect(find.text('Jogaplar (1-nji wersiýa): 1 / 2'), findsOneWidget);

    await tapKey(t, 'fr-${e.a.id}');
    expect(find.text('Jogaplary barlamak'), findsOneWidget);
    expect(find.text('Öňki jogapdan tapawutly'), findsOneWidget);
    expect(find.text('Täze jogaplar'), findsOneWidget);
    expect(find.text('Tassykla we sakla (1)'), findsOneWidget); // köne jogap saýlanana çenli goralýar
    await tapKey(t, 'rv-new-${qs[1].id}');
    expect(find.text('Tassykla we sakla (2)'), findsOneWidget);
    await tapKey(t, 'rv-save');
    expect(find.text('2 jogap saklandy'), findsOneWidget);
    final ans = e.c.procurement.answers(e.l.id, e.a.id, 1);
    expect(ans[qs[1].id]!.value, const TextValue('2 ýyl'));
    expect(ans[qs[0].id]!.value, const NumberValue(500, 't/aý'));
    expect(find.text('Jogaplar (1-nji wersiýa): 2 / 2'), findsOneWidget);
  });

  testWidgets('jogaby al: başga üpjünçiniň faýly — düşündiriş; barlagdan çykylsa hiç zat saklanmaýar', (t) async {
    final e = await setup();
    e.files.next = await filledFor(e, e.b, ['1', '2']);
    await openForm(t, e);
    await tapKey(t, 'fr-${e.a.id}');
    expect(find.textContaining('başga üpjünçiniň soragnamasy (Anhui Yarn)'), findsOneWidget);
    await tapKey(t, 'imp-ok');

    e.files.next = await filledFor(e, e.a, ['1', '2']);
    await tapKey(t, 'fr-${e.a.id}');
    expect(find.text('Jogaplary barlamak'), findsOneWidget);
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(e.c.procurement.answers(e.l.id, e.a.id, 1), isEmpty);
    expect(e.files.deleted, hasLength(2));
  });

  testWidgets('jogaby bolan üpjünçi liniýadan aýrylmaýar; liniýa pozulmaýar', (t) async {
    final e = await setup();
    final q = e.c.procurement.currentVersion(e.l.id)!.questions.first;
    await e.c.procurement.applyAnswers(e.l.id, e.a.id, 1, {q.id: const QuestionAnswer(value: NumberValue(1))});
    await openProc(t, e.c);
    await tapKey(t, 'proc-project-${e.l.projectId}');
    await tapKey(t, 'line-${e.l.id}');
    await tapKey(t, 'cand-menu-${e.a.id}');
    await tapKey(t, 'cand-remove-${e.a.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(find.text('Bu üpjünçiniň bu liniýada jogaplary bar: aýryp bolmaýar.'), findsOneWidget);
    expect(e.c.procurement.candidates(e.l.id).length, 2);
    await tapKey(t, 'line-menu');
    await tapKey(t, 'line-delete');
    await tapKey(t, 'qa-confirm-delete');
    expect(find.textContaining('pozup bolmaýar, arhiwe geçirip bilersiňiz'), findsOneWidget);
    expect(e.c.procurement.lineById(e.l.id), isNotNull);
  });
}
