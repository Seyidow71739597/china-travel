/// PowerPoint sunumundaki soru tablolarını okur (Soraglar'a almak için).
///
/// Başlık satırında «Sorag» / «Вопрос» / «Question» sütunu olan tablolar okunur; o sütunun boş
/// olmayan hücreleri sorudur. «Nämä seretmeli» tablolarında o hücre soru, «✗ Kabul edip bilmeýäris» ve
/// «✓ Kabul edýäris» sütunları kabul ölçütleri. Bölüm = slayt başlığı. Slayt sırası `presentation.xml`'den.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class PptxQuestion {
  const PptxQuestion({required this.section, required this.text, this.reject = '', this.accept = ''});

  /// Slayt başlığı; başlıksız slaytta boş.
  final String section;
  final String text;

  /// Kabul ölçütleri (✗ / ✓); «Sorag» tablosunda boş.
  final String reject;
  final String accept;
}

class PptxQuestions {
  const PptxQuestions({required this.title, required this.questions});

  /// İlk başlıklı slaytın başlığı; hiç yoksa boş.
  final String title;
  final List<PptxQuestion> questions;
}

const _headers = {'sorag', 'вопрос', 'question'};
const _criteriaHeaders = {'nämä seretmeli', 'на что смотреть'};

/// Ölçüt sütunu: ✗ (kabul edilmez) önce bakılır, çünkü «не принимаем» «принимаем»ı içerir.
bool _isReject(String h) => h.contains('✗') || h.contains('bilmeýäris') || h.contains('не принимаем');
bool _isAccept(String h) =>
    !_isReject(h) && (h.contains('✓') || h.contains('kabul edýäris') || h.contains('принимаем'));

String _text(XmlElement e) => e
    .findAllElements('a:p')
    .map((p) => p.findAllElements('a:t').map((t) => t.innerText).join().trim())
    .where((s) => s.isNotEmpty)
    .join(' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Zip / sunum değilse [FormatException].
PptxQuestions readPptxQuestions(Uint8List bytes) {
  final List<XmlDocument> slides;
  try {
    final zip = ZipDecoder().decodeBytes(bytes);
    XmlDocument xml(String name) {
      final f = zip.findFile(name);
      if (f == null) throw FormatException('no $name');
      return XmlDocument.parse(utf8.decode(f.content as List<int>, allowMalformed: true));
    }

    final targets = {
      for (final r in xml('ppt/_rels/presentation.xml.rels').findAllElements('Relationship'))
        r.getAttribute('Id')!: r.getAttribute('Target')!,
    };
    slides = [
      for (final id in xml('ppt/presentation.xml').findAllElements('p:sldId'))
        if (targets[id.getAttribute('r:id')] case final t?) xml('ppt/${t.replaceFirst(RegExp(r'^/?ppt/'), '')}'),
    ];
  } on FormatException {
    rethrow;
  } catch (e) {
    throw FormatException('not a pptx: $e');
  }

  var title = '';
  final out = <PptxQuestion>[];
  for (final s in slides) {
    final section = s
            .findAllElements('p:sp')
            .where((sp) => sp.findAllElements('p:ph').any((ph) {
                  final t = ph.getAttribute('type');
                  return t == 'title' || t == 'ctrTitle';
                }))
            .map(_text)
            .firstOrNull ??
        '';
    if (title.isEmpty) title = section;
    for (final tbl in s.findAllElements('a:tbl')) {
      final rows = tbl.findElements('a:tr').map((tr) => tr.findElements('a:tc').map(_text).toList()).toList();
      if (rows.isEmpty) continue;
      final head = [for (final h in rows.first) h.toLowerCase()];
      final col = head.indexWhere(_headers.contains);
      final crit = head.indexWhere(_criteriaHeaders.contains);
      if (col >= 0) {
        for (final r in rows.skip(1)) {
          if (col < r.length && r[col].isNotEmpty) out.add(PptxQuestion(section: section, text: r[col]));
        }
      } else if (crit >= 0) {
        final rej = head.indexWhere(_isReject), acc = head.indexWhere(_isAccept);
        String cell(List<String> r, int i) => i >= 0 && i < r.length ? r[i] : '';
        for (final r in rows.skip(1)) {
          if (cell(r, crit).isEmpty) continue;
          out.add(PptxQuestion(section: section, text: r[crit], reject: cell(r, rej), accept: cell(r, acc)));
        }
      }
    }
  }
  return PptxQuestions(title: title, questions: out);
}
