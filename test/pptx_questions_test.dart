import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/office/pptx_questions.dart';

const _ns = 'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"';

String _cell(String text) =>
    '<a:tc><a:txBody><a:bodyPr/>${text.split('\n').map((l) => '<a:p><a:r><a:t>$l</a:t></a:r></a:p>').join()}'
    '</a:txBody></a:tc>';

String _table(List<List<String>> rows) => '<p:graphicFrame><a:graphic><a:graphicData><a:tbl>'
    '${rows.map((r) => '<a:tr>${r.map(_cell).join()}</a:tr>').join()}'
    '</a:tbl></a:graphicData></a:graphic></p:graphicFrame>';

String slideXml({String? title, String body = '', List<List<String>>? table}) => '<p:sld $_ns><p:cSld><p:spTree>'
    '${title == null ? '' : '<p:sp><p:nvSpPr><p:nvPr><p:ph type="title"/></p:nvPr></p:nvSpPr>'
        '<p:txBody><a:p><a:r><a:t>$title</a:t></a:r></a:p></p:txBody></p:sp>'}'
    '${body.isEmpty ? '' : '<p:sp><p:txBody><a:p><a:r><a:t>$body</a:t></a:r></a:p></p:txBody></p:sp>'}'
    '${table == null ? '' : _table(table)}'
    '</p:spTree></p:cSld></p:sld>';

/// [order]: slide dosya numaraları sunumdaki sırayla (dosya adı sırası farklı olabilir).
Uint8List pptxFixture(Map<int, String> slides, List<int> order) {
  final a = Archive();
  void add(String name, String text) {
    final b = utf8.encode(text);
    a.addFile(ArchiveFile(name, b.length, b));
  }

  add(
      'ppt/presentation.xml',
      '<p:presentation $_ns><p:sldIdLst>${order.map((n) => '<p:sldId id="${255 + n}" r:id="rId$n"/>').join()}'
          '</p:sldIdLst></p:presentation>');
  add(
      'ppt/_rels/presentation.xml.rels',
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '${slides.keys.map((n) => '<Relationship Id="rId$n" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide$n.xml"/>').join()}'
          '</Relationships>');
  for (final e in slides.entries) {
    add('ppt/slides/slide${e.key}.xml', e.value);
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  test('«Sorag» sütunundaky soraglar slaýd tertibinde; bölüm = slaýd ady; ilkinji ady sunumyň ady', () {
    final bytes = pptxFixture({
      1: slideXml(title: 'Ekstruziýa: soraglar', body: 'EMELI OT ZAWODY'),
      2: slideXml(title: 'Dozator', table: [
        ['№', 'Sorag', 'XST jogaby', 'Ruisheng jogaby'],
        ['1', 'Dozator näçe komponentli?', '', ''],
        ['2', 'Takyklygy näçe %?\nÖlçeg usuly?', '', ''],
        ['3', '  ', '', ''],
      ]),
      3: slideXml(title: 'Biziň talabymyz', table: [
        ['№', 'Nämä seretmeli', '✗ Kabul edip bilmeýäris', '✓ Kabul edýäris'],
        ['1', 'Dtex aralygy', 'Diňe käbir', 'Hemmesi'],
      ]),
      4: slideXml(title: 'Liniýa', table: [
        ['№', 'Sorag', 'Jogap'],
        ['1', 'Öndürijilik sagatda näçe kg?', ''],
      ]),
    }, [
      1,
      4,
      2,
      3
    ]);
    final r = readPptxQuestions(bytes);
    expect(r.title, 'Ekstruziýa: soraglar');
    expect(r.questions.map((q) => (q.section, q.text)), [
      ('Liniýa', 'Öndürijilik sagatda näçe kg?'),
      ('Dozator', 'Dozator näçe komponentli?'),
      ('Dozator', 'Takyklygy näçe %? Ölçeg usuly?'),
      ('Biziň talabymyz', 'Dtex aralygy'),
    ]);
  });

  test('«Nämä seretmeli» tablisasy: ady sorag, ✗ we ✓ sütünleri ölçeg', () {
    final bytes = pptxFixture({
      1: slideXml(title: 'Biziň talabymyz: Liniýa', table: [
        ['№', 'Nämä seretmeli', '✗ Kabul edip bilmeýäris', '✓ Kabul edýäris'],
        ['1', 'Öndürijilik', '«200 kg/sag» diýilýär,\nýöne material aýdylmaýar.', 'Kepillendirilen kg/sag ýazmaça.'],
        ['2', '', 'boş at', 'atlanýar'],
      ]),
      2: slideXml(title: 'Требования', table: [
        ['На что смотреть', 'Не принимаем', 'Принимаем'],
        ['Гарантия', 'Только «1 год»', 'Срок и узлы письменно'],
      ]),
    }, [
      1,
      2
    ]);
    final q = readPptxQuestions(bytes).questions;
    expect(
        q.map((x) => '${x.section}|${x.text}|${x.reject}|${x.accept}').join('\n'),
        'Biziň talabymyz: Liniýa|Öndürijilik|«200 kg/sag» diýilýär, ýöne material aýdylmaýar.|Kepillendirilen kg/sag ýazmaça.\n'
        'Требования|Гарантия|Только «1 год»|Срок и узлы письменно');
  });

  test('rusça we iňlisçe sütün ady; slaýd ady ýok bolsa bölüm boş', () {
    final bytes = pptxFixture({
      1: slideXml(table: [
        ['Вопрос', 'Ответ'],
        ['Какая мощность?', ''],
      ]),
      2: slideXml(title: 'B', table: [
        ['No', 'Question'],
        ['1', 'Warranty?'],
      ]),
    }, [
      1,
      2
    ]);
    final r = readPptxQuestions(bytes);
    expect(r.title, 'B');
    expect(r.questions.map((q) => (q.section, q.text)), [('', 'Какая мощность?'), ('B', 'Warranty?')]);
  });

  test('soragsyz sunum: boş sanaw; zaýalanan faýl: FormatException', () {
    final info = pptxFixture({1: slideXml(title: 'Çig mallar', body: 'LLDPE 79 %')}, [1]);
    expect(readPptxQuestions(info).questions, isEmpty);
    expect(() => readPptxQuestions(Uint8List.fromList([1, 2, 3])), throwsFormatException);
  });
}
