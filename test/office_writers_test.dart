import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/office/docx_report.dart';
import 'package:travel_planner/services/office/pptx_writer.dart';
import 'package:travel_planner/services/office/xlsx_writer.dart';
import 'package:xml/xml.dart';

Map<String, String> unzip(Uint8List b) => {
      for (final f in ZipDecoder().decodeBytes(b).files)
        if (f.isFile) f.name: utf8.decode(f.content as List<int>, allowMalformed: true),
    };

void main() {
  test('xlsx: sanlar san öýjügi, tekst inline; sahypa atlary arassalanýar; ähli XML dogry', () {
    final b = buildXlsx([
      XlsxSheet(
          name: 'Umumy/syn?',
          rows: [
            ['Sorag', 'A & B', null],
            ['Kuwwaty, t', 500, 700.5],
          ],
          headerRows: 1,
          colWidths: [30, 18]),
      XlsxSheet(name: 'Umumy/syn?', rows: [
        ['x'],
      ]),
    ]);
    final f = unzip(b);
    for (final e in f.entries) {
      if (e.key.endsWith('.xml') || e.key.endsWith('.rels')) XmlDocument.parse(e.value);
    }
    final wb = f['xl/workbook.xml']!;
    expect(wb, contains('name="Umumy_syn_"'));
    expect(wb, contains('name="Umumy_syn_ (2)"'));
    final s1 = f['xl/worksheets/sheet1.xml']!;
    expect(s1, contains('<c r="B2"><v>500</v></c>'));
    expect(s1, contains('<c r="C2"><v>700.5</v></c>'));
    expect(s1, contains('<is><t xml:space="preserve">A &amp; B</t></is>'));
    expect(s1, isNot(contains('r="C1"'))); // boş öýjük ýazylmaýar
    expect(s1, contains('s="1"')); // sözbaşy setiri
  });

  test('pptx: slaýdlar, tekst we tablisa; mazmun görnüşleri we baglanyşyklar doly', () {
    final b = buildPptx([
      const PptxSlide.cover(title: 'Zawod', subtitle: 'Satyn alyş'),
      const PptxSlide(title: 'Üpjünçiler', bullets: ['A', 'B <C>']),
      const PptxSlide(title: 'Baha', table: [
        ['', 'A', 'B'],
        ['Baha', '100 USD', '140 USD'],
      ]),
    ]);
    final f = unzip(b);
    for (final e in f.entries) {
      if (e.key.endsWith('.xml') || e.key.endsWith('.rels')) XmlDocument.parse(e.value);
    }
    for (var i = 1; i <= 3; i++) {
      expect(f.containsKey('ppt/slides/slide$i.xml'), isTrue);
      expect(f['[Content_Types].xml'], contains('/ppt/slides/slide$i.xml'));
      expect(f['ppt/_rels/presentation.xml.rels'], contains('slides/slide$i.xml'));
    }
    expect(f['ppt/slides/slide2.xml'], contains('B &lt;C&gt;'));
    expect(f['ppt/slides/slide3.xml'], contains('<a:tbl>'));
    expect(f['ppt/slides/slide3.xml'], contains('140 USD'));
    expect(f.containsKey('ppt/slideMasters/slideMaster1.xml'), isTrue);
    expect(f.containsKey('ppt/theme/theme1.xml'), isTrue);
  });

  test('docx hasabat: sözbaşy, maglumat tablisasy, köp sütünli tablisa, sanaw; XML dogry', () {
    final b = buildReportDocx(ReportDoc(
      title: 'Karar',
      companyName: 'ABC',
      companyContact: 'Aşgabat',
      meta: const [('Taslama', 'Zawod'), ('Liniýa', 'Ýüplik')],
      blocks: const [
        RHeading('Netije'),
        RText('Saýlanan: A & B'),
        RGrid([
          ['Üpjünçi', 'Bal'],
          ['A', '80.0'],
        ]),
        RBullets(['bir', 'iki']),
      ],
    ));
    final f = unzip(b);
    for (final e in f.entries) {
      if (e.key.endsWith('.xml') || e.key.endsWith('.rels')) XmlDocument.parse(e.value);
    }
    final d = f['word/document.xml']!;
    expect(d, contains('Saýlanan: A &amp; B'));
    expect(d, contains('Zawod'));
    expect(d, contains('<w:tbl>'));
    expect('<w:tbl>'.allMatches(d).length, 2);
    expect(d, contains('• bir'));
  });
}
