import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/docx/questionnaire_docx.dart';
import 'package:xml/xml.dart';

const labels = WordLabels(
  title: 'Tehniki soragnama',
  project: 'Taslama',
  refNo: 'Belgi',
  line: 'Liniýa',
  supplier: 'Üpjünçi',
  version: 'Wersiýa',
  date: 'Senesi',
  intro: 'Jogaplary meýdançalara ýazyň.',
  placeholder: 'Jogabyňyzy şu ýere ýazyň',
  unit: 'Ölçeg birligi',
  yesNo: 'Hawa / Ýok',
  chooseOne: 'Birini saýlaň',
  chooseMany: 'Birnäçesini saýlap bolýar',
  dateHint: 'Senesi (gg.aa.ýýýý)',
  numberHint: 'San',
  required: 'hökmany',
  extras: 'Goşmaça soraglar',
  noGroup: 'Umumy',
);

FormQuestion fq(String id, String title,
        {AnswerType type = AnswerType.shortText,
        String group = '',
        String unit = '',
        List<ChoiceOption> options = const [],
        bool required = false}) =>
    FormQuestion(
        id: id,
        sourceId: 's-$id',
        title: title,
        type: type,
        groupName: group,
        unit: unit,
        options: options,
        required: required,
        description: id.startsWith('q1') ? 'Aýda näçe tonna?' : '');

/// 1×1 PNG (IHDR ölçegleri bilen).
final png = Uint8List.fromList(base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAYAAAC56t6BAAAAEklEQVR4nGP8z8DwnwEJMDEgAQBHIAEDyQ6t7gAAAABJRU5ErkJggg=='));

QuestionnaireDocData data({Uint8List? logo}) => QuestionnaireDocData(
      company: const CompanyProfile(name: 'Zaxo <HJ> & Co', phone: '+993', email: 'info@zaxo.tm'),
      logo: logo,
      projectId: 'p1',
      projectName: 'Futbol örtgisi zawody',
      refNo: 'PRJ-2026-001',
      lineId: 'line-1',
      lineName: 'Ýüplik liniýasy',
      supplierId: 'sup-1',
      supplierName: 'Zhejiang Tuft',
      supplierNameZh: '浙江簇绒',
      issueId: 'iss-1',
      version: QuestionnaireVersion(no: 2, publishedAt: DateTime(2026, 12, 11), questions: [
        fq('q1aaaaaa-0000', 'Kuwwaty', type: AnswerType.number, group: 'Önümçilik', unit: 't/aý', required: true),
        fq('q2bbbbbb-0000', 'Kepillik möhleti', group: 'Önümçilik'),
        fq('q3cccccc-0000', 'Haýsy reňk?',
            type: AnswerType.singleChoice, options: const [ChoiceOption('o1', 'Gyzyl'), ChoiceOption('o2', 'Gök')]),
        fq('q4dddddd-0000', 'Gurnamak bar my?', type: AnswerType.yesNo),
      ]),
      extras: [fq('x1eeeeee-0000', 'Zawody görmek bolarmy?', type: AnswerType.yesNo)],
      date: DateTime(2026, 12, 12),
      labels: labels,
    );

Archive unzip(Uint8List b) => ZipDecoder().decodeBytes(b);
XmlDocument xmlOf(Archive a, String name) => XmlDocument.parse(utf8.decode(a.findFile(name)!.content as List<int>));

void main() {
  test('docx: bölümler bar, XML dogry, soraglar tertipde, [Q-…] salgylary we sdt bellikleri', () {
    final a = unzip(buildQuestionnaireDocx(data()));
    for (final n in [
      '[Content_Types].xml',
      '_rels/.rels',
      'word/document.xml',
      'word/_rels/document.xml.rels',
      'word/styles.xml',
      'docProps/core.xml',
      'docProps/app.xml',
      'docProps/custom.xml',
    ]) {
      expect(a.findFile(n), isNotNull, reason: n);
      xmlOf(a, n); // ýalňyş XML bolsa ýykylýar
    }
    final doc = xmlOf(a, 'word/document.xml');
    final text = doc.findAllElements('w:t').map((e) => e.innerText).join('|');
    expect(text, contains('Zaxo <HJ> & Co'));
    expect(text, contains('Ýüplik liniýasy'));
    expect(text, contains('浙江簇绒'));
    expect(text, contains('[Q-q1aaaaaa]'));
    expect(text, contains('Aýda näçe tonna?'));
    expect(text, contains('t/aý'));
    expect(text, contains('Gyzyl'));
    expect(text, contains('Hawa / Ýok'));
    expect(text, contains('Önümçilik'));
    expect(text, contains('Goşmaça soraglar'));
    expect(text.indexOf('Kuwwaty'), lessThan(text.indexOf('Kepillik')));

    final tags = [
      for (final s in doc.findAllElements('w:sdt'))
        s.findAllElements('w:tag').single.getAttribute('w:val'),
    ];
    expect(tags, ['ct:q:q1aaaaaa-0000', 'ct:q:q2bbbbbb-0000', 'ct:q:q3cccccc-0000', 'ct:q:q4dddddd-0000', 'ct:x:x1eeeeee-0000']);
    // jogap meýdançasy boş: diňe orun tutujy
    final first = doc.findAllElements('w:sdt').first;
    expect(first.findAllElements('w:showingPlcHdr'), isNotEmpty);
    expect(first.findAllElements('w:t').map((e) => e.innerText).join(), 'Jogabyňyzy şu ýere ýazyň');
  });

  test('docx: ýörite häsiýetler (forma, wersiýa, üpjünçi) okalýar', () {
    final a = unzip(buildQuestionnaireDocx(data()));
    final props = {
      for (final p in xmlOf(a, 'docProps/custom.xml').findAllElements('property'))
        p.getAttribute('name'): p.innerText,
    };
    expect(props, {
      'ct.schema': '1',
      'ct.kind': 'questionnaire',
      'ct.projectId': 'p1',
      'ct.lineId': 'line-1',
      'ct.supplierId': 'sup-1',
      'ct.version': '2',
      'ct.issueId': 'iss-1',
    });
    expect(readQuestionnaireProps(buildQuestionnaireDocx(data())),
        {'ct.schema': '1', 'ct.kind': 'questionnaire', 'ct.projectId': 'p1', 'ct.lineId': 'line-1', 'ct.supplierId': 'sup-1', 'ct.version': '2', 'ct.issueId': 'iss-1'});
  });

  test('docx: logo bar bolsa surat goşulýar, ölçegleri PNG-den', () {
    expect(imageSize(png), (2, 3));
    final a = unzip(buildQuestionnaireDocx(data(logo: png)));
    expect(a.findFile('word/media/logo.png'), isNotNull);
    expect(xmlOf(a, 'word/_rels/document.xml.rels').toXmlString(), contains('media/logo.png'));
    expect(xmlOf(a, 'word/document.xml').findAllElements('wp:inline'), isNotEmpty);
    expect(unzip(buildQuestionnaireDocx(data())).findFile('word/media/logo.png'), isNull);
    // tanalmaýan surat: logosyz
    expect(unzip(buildQuestionnaireDocx(data(logo: Uint8List.fromList([1, 2, 3])))).findFile('word/media/logo.png'),
        isNull);
  });

  test('JPEG ölçegleri okalýar', () {
    // SOI, APP0 (uzynlyk 4), SOF0: beýiklik 0x0010, ini 0x0020
    final jpg = Uint8List.fromList([
      0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, //
      0xFF, 0xC0, 0x00, 0x11, 0x08, 0x00, 0x10, 0x00, 0x20, 0x03,
    ]);
    expect(imageSize(jpg), (32, 16));
  });
}
