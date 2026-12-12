import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/l10n/app_localizations.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/services/docx/questionnaire_docx.dart';
import 'package:travel_planner/ui/labels.dart';
import 'package:xml/xml.dart';

import 'answer_import_test.dart' show fill, ph;
import 'proc_compare_test.dart' show fillData;
import 'proc_decision_test.dart' show scores;
import 'proc_import_test.dart' show setup;
import 'questionnaire_docx_test.dart' show labels;

final tk = lookupAppLocalizations(const Locale('tk'));
final ru = lookupAppLocalizations(const Locale('ru'));

Map<String, String> unzip(Uint8List b) => {
      for (final f in ZipDecoder().decodeBytes(b).files)
        if (f.isFile && (f.name.endsWith('.xml') || f.name.endsWith('.rels')))
          f.name: utf8.decode(f.content as List<int>),
    };

/// Paketiň ähli XML bölekleri dogry bolmaly; görünýän tekst (teglerden arassalanan) gaýtarylýar.
String texts(Uint8List b, bool Function(String name) part) {
  final f = unzip(b);
  for (final e in f.entries) {
    XmlDocument.parse(e.value);
  }
  final keys = f.keys.where(part).toList()..sort(_natural);
  return [
    for (final k in keys)
      XmlDocument.parse(f[k]!).findAllElements('*').where((e) => e.localName == 't').map((e) => e.innerText).join('|')
  ].join('\n');
}

int _natural(String a, String b) {
  int n(String s) => int.tryParse(RegExp(r'(\d+)\.xml$').firstMatch(s)?.group(1) ?? '') ?? 0;
  return n(a) == 0 || n(b) == 0 ? a.compareTo(b) : n(a).compareTo(n(b));
}

List<String> slides(Uint8List b) {
  final f = unzip(b);
  final names = f.keys.where((k) => RegExp(r'^ppt/slides/slide\d+\.xml$').hasMatch(k)).toList()..sort(_natural);
  return [
    for (final k in names)
      XmlDocument.parse(f[k]!).findAllElements('*').where((e) => e.localName == 't').map((e) => e.innerText).join('|'),
  ];
}

void main() {
  test('nusga Word: üpjünçisiz, ct.supplierId ýok; islendik üpjünçä jogap hökmünde alynýar', () async {
    final e = await setup();
    final docs = e.c.library.docs.length;
    final r = (await e.c.makeLineTemplateWord(e.l.id, labels, fileName: 'Nusga'))!;
    expect(e.c.library.docs.length, docs + 1);
    expect(r.doc.originalFileName, 'Nusga.docx');
    final props = readQuestionnaireProps(r.bytes);
    expect(props['ct.kind'], 'template');
    expect(props['ct.version'], '1');
    expect(props.containsKey('ct.supplierId'), isFalse);
    expect(props.containsKey('ct.issueId'), isFalse);
    expect(e.c.procurement.issues(e.l.id, e.a.id), isEmpty); // iberilen hasaplanmaýar

    final qs = e.c.procurement.currentVersion(e.l.id)!.questions;
    e.files.next = fill(r.bytes, {
      'ct:q:${qs[0].id}': ['500'],
      'ct:q:${qs[1].id}': ['2 ýyl']
    });
    final imp = (await e.c.pickAnswerDocx(e.l.id, e.b.id, placeholders: ph))!;
    expect(imp.problem, isNull);
    expect(imp.versionNo, 1);
  });

  test('jogaplar Word: jogaplar, bellik, jogapsyz sorag, wersiýa; Kitaphana goşulýar', () async {
    final e = await setup();
    await fillData(e);
    final a = (await e.c.makeAnswersWord(e.l.id, e.a.id, reportText(tk), fileName: 'J'))!;
    final ta = texts(a.bytes, (n) => n == 'word/document.xml');
    for (final s in [
      'Üpjünçiniň jogaplary',
      'Zawod',
      'Ýüplik',
      'Zhejiang Tuft',
      'Kuwwaty',
      '500 t/aý',
      '2 ýyl',
      'kontrakt boýunça'
    ]) {
      expect(ta, contains(s));
    }
    final b = (await e.c.makeAnswersWord(e.l.id, e.b.id, reportText(tk), fileName: 'J2'))!;
    final tb = texts(b.bytes, (n) => n == 'word/document.xml');
    expect(tb, contains('700 t/aý'));
    expect(tb, contains('Jogap ýok')); // Kepillik jogapsyz
    expect(e.c.library.docs.where((d) => d.originalFileName == 'J2.docx'), hasLength(1));
  });

  test('teklip Word: belgi, baha düzümi, şertler', () async {
    final e = await setup();
    final pc = e.c.procurement;
    final q = (await pc.saveQuote(QuoteDraft(
      lineId: e.l.id,
      supplierId: e.a.id,
      number: 'QT-7',
      items: const {QuoteItemKind.equipment: Money(90, 'USD'), QuoteItemKind.transport: Money(10, 'USD')},
      delivery: '60 gün',
      warranty: '24 aý',
      payment: '30/70',
    )))!;
    final r = (await e.c.makeQuoteWord(q.id, reportText(tk), fileName: 'T'))!;
    final t = texts(r.bytes, (n) => n == 'word/document.xml');
    for (final s in [
      'Täjirçilik teklibi',
      'QT-7',
      'Enjam',
      '90 USD',
      'Daşamak',
      '100 USD',
      '60 gün',
      '24 aý',
      '30/70',
      'Zhejiang Tuft'
    ]) {
      expect(t, contains(s));
    }
  });

  test('karar Word: karar ýok bolsa aýdylýar; kabul edilenden soň ýeňiji, bal, baha, düşündiriş, orunlar', () async {
    final e = await setup();
    await fillData(e);
    await scores(e);
    final before = texts(
        (await e.c.makeDecisionWord(e.l.id, reportText(tk), fileName: 'K0'))!.bytes, (n) => n == 'word/document.xml');
    expect(before, contains('Ýeňiji saýlanmady'));

    await e.c.procurement
        .decide(e.l.id, e.a.id, strengths: 'kuwwat ýokary', weaknesses: 'gymmat', notes: 'iň gowy hil');
    final t = texts(
        (await e.c.makeDecisionWord(e.l.id, reportText(tk), fileName: 'K1'))!.bytes, (n) => n == 'word/document.xml');
    for (final s in [
      'Satyn alyş karary',
      'Saýlanan: Zhejiang Tuft',
      '80.0',
      '100 USD',
      'kuwwat ýokary',
      'gymmat',
      'iň gowy hil',
      'Anhui Yarn',
      '40.0',
      'Hil'
    ]) {
      expect(t, contains(s));
    }
    expect(t, isNot(contains('Ýeňiji saýlanmady')));
  });

  test('Excel: umumy syn + liniýa sahypasy; sanlar san bolup galýar; jogap ýok, bal, orun', () async {
    final e = await setup();
    await fillData(e);
    await scores(e);
    final p = e.c.procurement.projectById(e.l.projectId)!;
    final r = (await e.c.makeExcel(p.id, reportText(tk), fileName: 'X'))!;
    expect(r.doc.originalFileName, 'X.xlsx');
    final f = unzip(r.bytes);
    for (final v in f.values) {
      XmlDocument.parse(v);
    }
    expect(f['xl/workbook.xml'], contains('name="Umumy syn"'));
    expect(f['xl/workbook.xml'], contains('name="Ýüplik"'));
    final line = f['xl/worksheets/sheet2.xml']!;
    expect(line, contains('<v>500</v>'));
    expect(line, contains('<v>700</v>'));
    expect(line, contains('<v>80</v>')); // jemi bal san
    expect(line, contains('>Jogap ýok<'));
    expect(line, contains('>Jemi bal<'));
    expect(line, contains('>Orun<'));
    expect(line, contains('>100 USD<'));
    expect(f['xl/worksheets/sheet1.xml'], contains('>Zawod<'));

    // diňe bir liniýa: umumy syn + şol liniýa
    final one = unzip((await e.c.makeExcel(p.id, reportText(tk), lineId: e.l.id, fileName: 'X1'))!.bytes);
    expect(one.keys.where((k) => k.startsWith('xl/worksheets/')), hasLength(2));
  });

  test('PowerPoint: 12 slaýd, hakyky maglumatlar; karar ýok bolsa oýlanyp tapylmaýar', () async {
    final e = await setup();
    await fillData(e);
    await scores(e);
    final p = e.c.procurement.projectById(e.l.projectId)!;
    final s = slides((await e.c.makePresentation(p.id, reportText(tk), fileName: 'P'))!.bytes);
    expect(s, hasLength(12));
    expect(s[0], contains('Zawod'));
    expect(s[2], contains('Ýüplik'));
    expect(s[3], contains('Zhejiang Tuft'));
    expect(s[4], contains('Kepillik')); // tehniki: san däl soraglar
    expect(s[5], contains('100 USD'));
    expect(s[5], contains('1 000 CNY'));
    expect(s[6], contains('500 t/aý')); // kuwwat: san soraglary
    expect(s[8], contains('Hil'));
    expect(s[9], contains('80.0'));
    expect(s[10], contains('Ýeňiji saýlanmady'));
    expect(s[11], contains('Ýeňiji saýlanmady'));

    await e.c.procurement.decide(e.l.id, e.a.id, notes: 'iň gowy hil');
    final d = slides((await e.c.makePresentation(p.id, reportText(tk), lineId: e.l.id, fileName: 'P1'))!.bytes);
    expect(d, hasLength(12));
    expect(d[0], contains('Ýüplik'));
    expect(d[10], contains('Zhejiang Tuft'));
    expect(d[11], contains('iň gowy hil'));
  });

  test('köp üpjünçi: sütünler slaýdlara bölünýär (4-den köp däl)', () async {
    final e = await setup();
    final pc = e.c.procurement;
    for (var i = 0; i < 4; i++) {
      final s = (await pc.createSupplier(SupplierDetails(name: 'Firma $i')))!;
      await pc.addCandidate(e.l.id, s.id);
    }
    final p = pc.projectById(e.l.projectId)!;
    final s = slides((await e.c.makePresentation(p.id, reportText(tk), fileName: 'P'))!.bytes);
    expect(s.length, greaterThan(12));
    final tech = s.where((x) => x.startsWith('Tehniki deňeşdirme')).toList();
    expect(tech, hasLength(2)); // 6 üpjünçi → 4 + 2
    expect(tech[1], contains('Firma 3'));
  });

  test('rus dilinde hasabat', () async {
    final e = await setup();
    await fillData(e);
    final t = texts((await e.c.makeAnswersWord(e.l.id, e.b.id, reportText(ru), fileName: 'R'))!.bytes,
        (n) => n == 'word/document.xml');
    expect(t, contains('Ответы поставщика'));
    expect(t, contains('Нет ответа'));
  });
}
