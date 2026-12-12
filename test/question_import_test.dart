import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/office/pptx_writer.dart';
import 'package:travel_planner/services/question_import.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'pptx_questions_test.dart' show pptxFixture, slideXml;
import 'proc_import_test.dart' show FakeFiles;
import 'qa_screen_test.dart' show openQa, tapKey;
import 'proc_screen_test.dart' show FakeLocation, FakePhotos;
import 'proc_word_test.dart' show FakeExport;

Future<(AppController, FakeFiles)> setup() async {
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
  return (c, files);
}

/// Uygulamanın kendi PowerPoint yazıcısıyla soru tablolu sunum (başlıklar `ph` değil: bölüm boş).
Uint8List deck() => buildPptx([
      const PptxSlide.cover(title: 'Towlaýjy'),
      const PptxSlide(title: 'Şpindel', table: [
        ['№', 'Sorag', 'Jogap'],
        ['1', 'TFO ýa-da halkaly?', ''],
        ['2', 'Kepillik näçe ýyl?', ''],
      ]),
    ]);

void main() {
  test('PPTX saýlanýar: soraglar we bar bolanlar bellenýär; göçürme pozulýar; hiç zat goşulmaýar', () async {
    final (c, files) = await setup();
    await c.qa.createTemplate(title: 'kepillik  näçe ýyl?', type: AnswerType.shortText);
    files
      ..name = 'Towlaýjy soraglar.pptx'
      ..next = deck();
    final imp = (await c.pickQuestionPptx())!;
    expect(imp.problem, isNull);
    expect(imp.groupName, 'Towlaýjy soraglar');
    expect(imp.items.map((i) => (i.text, i.exists)), [('TFO ýa-da halkaly?', false), ('Kepillik näçe ýyl?', true)]);
    expect(files.deleted, hasLength(1));
    expect(c.qa.libraryQuestions, hasLength(1));
  });

  test('PPTX däl, zaýalanan ýa-da soragsyz faýl: sebäp; saýlanmasa null', () async {
    final (c, files) = await setup();
    expect(await c.pickQuestionPptx(), isNull);
    files
      ..name = 'a.docx'
      ..next = deck();
    expect((await c.pickQuestionPptx())!.problem, QuestionImportProblem.notPptx);
    files
      ..name = 'b.pptx'
      ..next = Uint8List.fromList([1, 2, 3]);
    expect((await c.pickQuestionPptx())!.problem, QuestionImportProblem.unreadable);
    files.next = buildPptx([
      const PptxSlide(title: 'Maglumat', bullets: ['LLDPE 79 %'])
    ]);
    expect((await c.pickQuestionPptx())!.problem, QuestionImportProblem.noQuestions);
    expect(files.deleted, hasLength(3));
  });

  testWidgets('Soraglar: resminamadan sorag al — barlag, saýlamak, üýtgetmek, topar we görnüş, goşmak', (t) async {
    final (c, files) = await setup();
    await c.qa.createTemplate(title: 'Kepillik näçe ýyl?', type: AnswerType.shortText);
    files
      ..name = 'towlayjy.pptx'
      ..next = pptxFixture({
        1: slideXml(title: 'Towlaýjy: soraglar'),
        2: slideXml(title: 'Şpindel', table: [
          ['№', 'Sorag', 'Jogap'],
          ['1', 'TFO ýa-da halkaly?', ''],
          ['2', 'Kepillik näçe ýyl?', ''],
          ['3', 'Tizlik näçe?', ''],
        ]),
      }, [
        1,
        2
      ]);
    await openQa(t, c);
    await tapKey(t, 'qa-import');
    expect(find.text('Soraglary barlaň'), findsOneWidget);
    expect(find.text('Eýýäm bar'), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const ValueKey('qi-group'))).controller!.text, 'Towlaýjy: soraglar');
    expect(find.text('2 soragy goş'), findsOneWidget);
    await tapKey(t, 'qi-check-2');
    expect(find.text('1 soragy goş'), findsOneWidget);
    await tapKey(t, 'qi-edit-0');
    await t.enterText(find.byKey(const ValueKey('qi-edit-field')), 'TFO ýa-da halkaly şpindel?');
    await tapKey(t, 'qi-edit-save');
    expect(find.text('TFO ýa-da halkaly şpindel?'), findsOneWidget);
    await tapKey(t, 'qi-confirm');
    expect(find.text('1 sorag goşuldy'), findsOneWidget);
    final added = c.qa.libraryQuestions.last;
    expect(
        (added.title, added.tags.join(), added.type), ('TFO ýa-da halkaly şpindel?', 'Şpindel', AnswerType.longText));
    expect(c.qa.groups.single.name, 'Towlaýjy: soraglar');
    expect(c.qa.libraryQuestions, hasLength(2));
  });

  testWidgets('«Nämä seretmeli» tablisasy: barlagda ✗/✓ görünýär, ölçegler bilen goşulýar', (t) async {
    final (c, files) = await setup();
    files
      ..name = 'ekstruziya.pptx'
      ..next = pptxFixture({
        1: slideXml(title: 'Biziň talabymyz: Liniýa', table: [
          ['№', 'Nämä seretmeli', '✗ Kabul edip bilmeýäris', '✓ Kabul edýäris'],
          ['1', 'Öndürijilik', '«200 kg/sag» diýilýär', 'Kepillendirilen kg/sag ýazmaça'],
        ]),
      }, [
        1
      ]);
    await openQa(t, c);
    await tapKey(t, 'qa-import');
    expect(find.textContaining('«200 kg/sag» diýilýär'), findsOneWidget);
    await tapKey(t, 'qi-confirm');
    final q = c.qa.libraryQuestions.single;
    expect((q.title, q.reject, q.accept), ('Öndürijilik', '«200 kg/sag» diýilýär', 'Kepillendirilen kg/sag ýazmaça'));
  });

  testWidgets('Soraglar: soragsyz faýl — düşündiriş, barlag açylmaýar', (t) async {
    final (c, files) = await setup();
    files
      ..name = 'info.pptx'
      ..next = pptxFixture({1: slideXml(title: 'Çig mal', body: 'LLDPE')}, [1]);
    await openQa(t, c);
    await tapKey(t, 'qa-import');
    expect(find.text('Faýlda «Sorag» ýa-da «Вопрос» sütünli tablisa ýok.'), findsOneWidget);
    expect(find.text('Soraglary barlaň'), findsNothing);
  });
}
