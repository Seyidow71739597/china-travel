import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/answer_import.dart';
import 'package:travel_planner/services/docx/answer_reader.dart';
import 'package:travel_planner/services/docx/questionnaire_docx.dart';
import 'package:xml/xml.dart';

import 'questionnaire_docx_test.dart' show data, fq;

const ph = {'Jogabyňyzy şu ýere ýazyň', 'Впишите ответ здесь'};

Uint8List _rewrite(Uint8List docx, void Function(XmlDocument d) f) {
  final a = ZipDecoder().decodeBytes(docx);
  final out = Archive();
  for (final file in a.files) {
    var bytes = file.content as List<int>;
    if (file.name == 'word/document.xml') {
      final d = XmlDocument.parse(utf8.decode(bytes));
      f(d);
      bytes = utf8.encode(d.toXmlString());
    }
    out.addFile(ArchiveFile(file.name, bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(out));
}

XmlElement _p(String text) => XmlDocument.parse(
        '<w:p xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:r><w:t>$text</w:t></w:r></w:p>')
    .rootElement
    .copy();

/// Word-de doldurylan ýaly: orun tutujy aýrylýar, jogap paragraflary goýulýar.
Uint8List fill(Uint8List docx, Map<String, List<String>> answers) => _rewrite(docx, (d) {
      for (final sdt in d.findAllElements('w:sdt').toList()) {
        final tag = sdt.findAllElements('w:tag').single.getAttribute('w:val')!;
        final lines = answers[tag];
        if (lines == null) continue;
        sdt.findAllElements('w:showingPlcHdr').toList().forEach((e) => e.remove());
        final content = sdt.findElements('w:sdtContent').single;
        content.children.clear();
        content.children.addAll(lines.map(_p));
      }
    });

/// WPS ýaly: içerik dolandyryşlary aýrylýar; jogap [Q-…] setirinden soň adaty tekst.
Uint8List stripControls(Uint8List docx, Map<String, String> afterRef) => _rewrite(docx, (d) {
      for (final sdt in d.findAllElements('w:sdt').toList()) {
        sdt.parent!.children.remove(sdt);
      }
      for (final p in d.findAllElements('w:p').toList()) {
        final t = p.findAllElements('w:t').map((e) => e.innerText).join();
        for (final e in afterRef.entries) {
          if (t.contains(e.key)) {
            final i = p.parent!.children.indexOf(p);
            p.parent!.children.insert(i + 1, _p(e.value));
          }
        }
      }
    });

void main() {
  group('okamak', () {
    test('sdt jogaplary: bellik boýunça, köp paragraf, orun tutujy boş', () {
      final filled = fill(buildQuestionnaireDocx(data()), {
        'ct:q:q1aaaaaa-0000': ['500 t/aý'],
        'ct:q:q2bbbbbb-0000': ['2 ýyl', 'Hyzmat bilen'],
        'ct:x:x1eeeeee-0000': ['Hawa'],
      });
      final r = readAnswerDocx(filled, placeholders: ph);
      expect(r.props['ct.supplierId'], 'sup-1');
      expect(r.byRefs, isFalse);
      final m = {for (final a in r.answers) a.questionId: (a.extra, a.text)};
      expect(m['q1aaaaaa-0000'], (false, '500 t/aý'));
      expect(m['q2bbbbbb-0000'], (false, '2 ýyl\nHyzmat bilen'));
      expect(m['x1eeeeee-0000'], (true, 'Hawa'));
      expect(m['q3cccccc-0000'], (false, '')); // orun tutujy
    });

    test('orun tutujy belligi aýrylsa-da teksti boş sanalýar', () {
      final d = _rewrite(buildQuestionnaireDocx(data()), (x) {
        x.findAllElements('w:showingPlcHdr').toList().forEach((e) => e.remove());
      });
      expect(readAnswerDocx(d, placeholders: ph).answers.every((a) => a.text.isEmpty), isTrue);
    });

    test('dolandyryşlar ýok bolsa [Q-…] salgysy boýunça; sistemanyň çal setirleri girmeýär', () {
      final d = stripControls(buildQuestionnaireDocx(data()), {'[Q-q1aaaaaa]': '650', '[Q-q4dddddd]': 'Ýok'});
      final r = readAnswerDocx(d, placeholders: ph);
      expect(r.byRefs, isTrue);
      final m = {for (final a in r.answers) a.ref: a.text};
      expect(m['q1aaaaaa'], '650');
      expect(m['q4dddddd'], 'Ýok');
      expect(m['q2bbbbbb'], '');
      expect(m['q3cccccc'], '');
    });

    test('zaýalanan faýl: FormatException, ýykylmaýar', () {
      expect(() => readAnswerDocx(Uint8List.fromList([1, 2, 3]), placeholders: ph), throwsFormatException);
      final noDoc = Archive()..addFile(ArchiveFile('x.txt', 1, [65]));
      expect(() => readAnswerDocx(Uint8List.fromList(ZipEncoder().encode(noDoc)), placeholders: ph),
          throwsFormatException);
    });
  });

  group('bahany çözmek', () {
    FormQuestion q(AnswerType t, {List<ChoiceOption> options = const [], String unit = ''}) =>
        fq('id', 'S', type: t, options: options, unit: unit);
    const opts = [ChoiceOption('r', 'Gyzyl'), ChoiceOption('g', 'Gök'), ChoiceOption('y', 'Sary')];

    test('Hawa/Ýok dürli dillerde; dowamy bellige', () {
      for (final s in ['Hawa', 'hawa.', 'Да', 'yes', '是', 'Evet']) {
        expect(parseAnswer(q(AnswerType.yesNo), s)!.value, const YesNoValue(YesNo.yes), reason: s);
      }
      for (final s in ['Ýok', 'нет', 'No', '否', '没有']) {
        expect(parseAnswer(q(AnswerType.yesNo), s)!.value, const YesNoValue(YesNo.no), reason: s);
      }
      final a = parseAnswer(q(AnswerType.yesNo), 'Hawa, 2 ýyl kepillik')!;
      expect((a.value, a.note), (const YesNoValue(YesNo.yes), '2 ýyl kepillik'));
      expect(parseAnswer(q(AnswerType.yesNo), 'belki'), isNull);
      expect(parseAnswer(q(AnswerType.yesNo), 'N/A')!.notApplicable, isTrue);
    });

    test('san: bir san, birlik; köp san düşnüksiz; artykmaç tekst bellige', () {
      final n = q(AnswerType.number, unit: 't/aý');
      expect(parseAnswer(n, '500 t/aý')!.value, const NumberValue(500, 't/aý'));
      expect(parseAnswer(n, '1 200,5')!.value, const NumberValue(1200.5, 't/aý'));
      expect(parseAnswer(n, '1,200.5')!.value, const NumberValue(1200.5, 't/aý'));
      expect(parseAnswer(n, '500 t/aý')!.note, '');
      expect(parseAnswer(n, '500 (2 smenada)'), isNull);
      expect(parseAnswer(n, 'takmynan 500 töweregi')!.note, 'takmynan 500 töweregi');
      expect(parseAnswer(n, 'bilemok'), isNull);
    });

    test('sene: gg.aa.ýýýý, ýýýý-aa-gg, 2026年3月1日', () {
      final d = q(AnswerType.date);
      for (final s in ['01.03.2026', '1/3/2026', '2026-03-01', '2026年3月1日']) {
        expect(parseAnswer(d, s)!.value, DateValue(DateTime(2026, 3, 1)), reason: s);
      }
      expect(parseAnswer(d, '31.02.2026'), isNull);
      expect(parseAnswer(d, 'mart'), isNull);
    });

    test('saýlaw: takyk, bellikli, içinde ýeke; köp saýlaw', () {
      final s = q(AnswerType.singleChoice, options: opts);
      expect(parseAnswer(s, 'gök')!.value, const ChoiceValue('g'));
      expect(parseAnswer(s, '☒ Gyzyl')!.value, const ChoiceValue('r'));
      expect(parseAnswer(s, 'Biziňki Sary reňk')!.value, const ChoiceValue('y'));
      expect(parseAnswer(s, 'Gyzyl ýa-da Gök'), isNull);
      final m = q(AnswerType.multiChoice, options: opts);
      expect(parseAnswer(m, 'Gyzyl, Sary')!.value, const MultiChoiceValue(['r', 'y']));
      expect(parseAnswer(m, 'hiç biri'), isNull);
    });

    test('tekst: bolşy ýaly', () {
      expect(parseAnswer(q(AnswerType.longText), ' 2 ýyl\nHyzmat ')!.value, const TextValue('2 ýyl\nHyzmat'));
    });
  });

  group('barlag', () {
    final version = data().version;
    final extras = data().extras;

    test('täze, üýtgän, şol bir, düşnüksiz, jogapsyz, tanalmadyk', () {
      final doc = readAnswerDocx(
          fill(buildQuestionnaireDocx(data()), {
            'ct:q:q1aaaaaa-0000': ['500'],
            'ct:q:q2bbbbbb-0000': ['3 ýyl'],
            'ct:q:q3cccccc-0000': ['Mämişi'],
            'ct:x:x1eeeeee-0000': ['Hawa'],
          }),
          placeholders: ph);
      final withStranger = DocxAnswers(props: doc.props, byRefs: false, answers: [
        ...doc.answers,
        const RawAnswer(questionId: 'zzz', extra: false, ref: null, text: 'nämälim'),
      ]);
      final review = buildReview(questions: version.questions, extras: extras, doc: withStranger, existing: {
        'q2bbbbbb-0000': const QuestionAnswer(value: TextValue('2 ýyl')),
        'x1eeeeee-0000': const QuestionAnswer(value: YesNoValue(YesNo.yes)),
      });
      ReviewKind kindOf(String id) => review.firstWhere((r) => r.question?.id == id).kind;
      expect(kindOf('q1aaaaaa-0000'), ReviewKind.matched);
      expect(kindOf('q2bbbbbb-0000'), ReviewKind.overwrite);
      expect(kindOf('q3cccccc-0000'), ReviewKind.ambiguous);
      expect(kindOf('q4dddddd-0000'), ReviewKind.missing);
      expect(kindOf('x1eeeeee-0000'), ReviewKind.same);
      final odd = review.where((r) => r.kind == ReviewKind.unrecognized).single;
      expect((odd.question, odd.raw), (null, 'nämälim'));
      expect(review.firstWhere((r) => r.question?.id == 'q1aaaaaa-0000').incoming!.value,
          const NumberValue(500, 't/aý'));
    });

    test('salgy boýunça: belli bolmadyk salgy tanalmaýar', () {
      final doc = DocxAnswers(props: const {}, byRefs: true, answers: const [
        RawAnswer(questionId: null, extra: false, ref: 'q1aaaaaa', text: '700'),
        RawAnswer(questionId: null, extra: false, ref: 'deadbeef', text: 'x'),
      ]);
      final review = buildReview(questions: version.questions, extras: extras, doc: doc, existing: const {});
      expect(review.firstWhere((r) => r.question?.id == 'q1aaaaaa-0000').kind, ReviewKind.matched);
      expect(review.where((r) => r.kind == ReviewKind.unrecognized).single.ref, 'deadbeef');
    });
  });
}
