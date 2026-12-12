/// Firmanın doldurduğu Word soru formundan cevapları okur.
///
/// Önce `ct:q:` / `ct:x:` etiketli içerik denetimleri okunur. Belgede hiç etiket yoksa
/// (ör. başka programda denetimler silinmişse) görünür `[Q-…]` referansından sonraki,
/// kullanıcının yazdığı paragraflar alınır; uygulamanın gri ipucu/açıklama satırları
/// ve başlıklar alınmaz. Sıra tek başına kullanılmaz.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Okunmuş ham cevap. Etiketten okunduysa [questionId], referanstan okunduysa [ref] dolu.
class RawAnswer {
  const RawAnswer({required this.questionId, required this.extra, required this.ref, required this.text});
  final String? questionId;

  /// `ct:x:` (firmaya özel ek soru).
  final bool extra;

  /// `[Q-xxxxxxxx]` içindeki kısım.
  final String? ref;

  /// Boş = cevap yok (yer tutucu dahil).
  final String text;
}

class DocxAnswers {
  const DocxAnswers({required this.props, required this.answers, required this.byRefs});

  /// `ct.*` özel özellikleri (yoksa boş).
  final Map<String, String> props;
  final List<RawAnswer> answers;

  /// Etiket bulunamadı, referanslarla okundu.
  final bool byRefs;
}

/// Uygulamanın kendi yazdığı (cevap olmayan) metin renkleri: ipucu, açıklama, referans, yer tutucu.
const _systemColors = {'4B5563', '6B7280', '9CA3AF'};

final _refRe = RegExp(r'\[Q-([^\]\s]{1,8})\]');

String _paragraphText(XmlElement p, {bool skipSystem = false}) {
  final b = StringBuffer();
  for (final r in p.findAllElements('w:r')) {
    if (skipSystem) {
      final color = r.getElement('w:rPr')?.getElement('w:color')?.getAttribute('w:val')?.toUpperCase();
      if (color != null && _systemColors.contains(color)) continue;
    }
    for (final c in r.childElements) {
      switch (c.name.qualified) {
        case 'w:t':
          b.write(c.innerText);
        case 'w:br' || 'w:cr':
          b.write('\n');
        case 'w:tab':
          b.write('\t');
      }
    }
  }
  return b.toString();
}

String _clean(String s, Set<String> placeholders) {
  final t = s.trim();
  return placeholders.contains(t) ? '' : t;
}

/// Zip değilse ya da `word/document.xml` yoksa / bozuksa [FormatException].
DocxAnswers readAnswerDocx(Uint8List bytes, {required Set<String> placeholders}) {
  final XmlDocument doc;
  Map<String, String> props = const {};
  try {
    final zip = ZipDecoder().decodeBytes(bytes);
    final main = zip.findFile('word/document.xml');
    if (main == null) throw const FormatException('no document.xml');
    doc = XmlDocument.parse(utf8.decode(main.content as List<int>, allowMalformed: true));
    final custom = zip.findFile('docProps/custom.xml');
    if (custom != null) {
      try {
        props = {
          for (final p in XmlDocument.parse(utf8.decode(custom.content as List<int>)).findAllElements('property'))
            if (p.getAttribute('name') case final n? when n.startsWith('ct.')) n: p.innerText,
        };
      } catch (_) {
        props = const {};
      }
    }
  } on FormatException {
    rethrow;
  } catch (e) {
    throw FormatException('not a docx: $e');
  }

  final answers = <RawAnswer>[];
  for (final sdt in doc.findAllElements('w:sdt')) {
    final pr = sdt.getElement('w:sdtPr');
    final tag = pr?.getElement('w:tag')?.getAttribute('w:val') ?? '';
    final extra = tag.startsWith('ct:x:');
    if (!extra && !tag.startsWith('ct:q:')) continue;
    final content = sdt.getElement('w:sdtContent');
    final placeholder = pr?.getElement('w:showingPlcHdr') != null;
    final paras = content == null ? const <XmlElement>[] : content.findAllElements('w:p').toList();
    // denetim satır içiyse (paragraf yok) doğrudan koşular
    final raw = paras.isNotEmpty
        ? paras.map(_paragraphText).join('\n')
        : (content == null ? '' : _paragraphText(content));
    answers.add(RawAnswer(
      questionId: tag.substring(5),
      extra: extra,
      ref: null,
      text: placeholder ? '' : _clean(raw, placeholders),
    ));
  }
  if (answers.isNotEmpty) return DocxAnswers(props: props, answers: answers, byRefs: false);

  // Referanslarla: [Q-…] paragrafından sonraki, bir sonraki referansa kadar kullanıcı metni.
  final body = doc.findAllElements('w:body').firstOrNull;
  if (body == null) throw const FormatException('no body');
  String? ref;
  final lines = <String>[];
  void flush() {
    if (ref != null) {
      answers.add(RawAnswer(questionId: null, extra: false, ref: ref, text: _clean(lines.join('\n'), placeholders)));
    }
    lines.clear();
  }

  for (final p in body.findAllElements('w:p')) {
    final full = _paragraphText(p);
    final m = _refRe.firstMatch(full);
    if (m != null) {
      flush();
      ref = m.group(1);
      continue;
    }
    if (ref == null) continue;
    final style = p.getElement('w:pPr')?.getElement('w:pStyle')?.getAttribute('w:val');
    if (style == 'Heading1' || style == 'Title') continue;
    final t = _paragraphText(p, skipSystem: true).trim();
    if (t.isNotEmpty && !placeholders.contains(t)) lines.add(t);
  }
  flush();
  return DocxAnswers(props: props, answers: answers, byRefs: true);
}
