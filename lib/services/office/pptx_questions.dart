/// PowerPoint sunumundaki soru tablolarını okur (Soraglar'a almak için).
///
/// Başlık satırında «Sorag» / «Вопрос» / «Question» sütunu olan tablolar okunur; o sütunun boş
/// olmayan hücreleri sorudur. Bölüm = slayt başlığı. Slayt sırası `presentation.xml`'den.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class PptxQuestion {
  const PptxQuestion({required this.section, required this.text});

  /// Slayt başlığı; başlıksız slaytta boş.
  final String section;
  final String text;
}

class PptxQuestions {
  const PptxQuestions({required this.title, required this.questions});

  /// İlk başlıklı slaytın başlığı; hiç yoksa boş.
  final String title;
  final List<PptxQuestion> questions;
}

const _headers = {'sorag', 'вопрос', 'question'};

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
      final col = rows.first.indexWhere((h) => _headers.contains(h.toLowerCase()));
      if (col < 0) continue;
      for (final r in rows.skip(1)) {
        if (col < r.length && r[col].isNotEmpty) out.add(PptxQuestion(section: section, text: r[col]));
      }
    }
  }
  return PptxQuestions(title: title, questions: out);
}
