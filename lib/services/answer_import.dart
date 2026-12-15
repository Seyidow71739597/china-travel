/// Word'den okunan ham cevapları soru formuyla eşleştirir ve değerleri türe göre çözer.
/// Hiçbir şey kaydetmez: sonuç kullanıcının inceleyip onaylayacağı listedir.
library;

import '../models/procurement.dart';
import '../models/qa.dart';
import 'docx/answer_reader.dart';
import 'file_service.dart' show PickedDoc;
import 'docx/questionnaire_docx.dart' show questionRef;

/// İçe aktarma durdu: neden.
enum ImportProblem { notDocx, unreadable, otherSupplier, otherLine, unknownVersion, noQuestions, locked }

/// Seçilen Word'ün okunmuş hâli: inceleme listesi ya da sorun. Henüz hiçbir şey kaydedilmedi.
class AnswerImport {
  const AnswerImport({
    required this.lineId,
    required this.supplierId,
    this.file,
    this.problem,
    this.otherSupplierName,
    this.versionNo = 0,
    this.byRefs = false,
    this.noProps = false,
    this.items = const [],
    this.sourceTitle = '',
  });
  final String lineId;
  final String supplierId;

  /// Uygulama klasörüne kopyalanmış dosya.
  final PickedDoc? file;
  final ImportProblem? problem;
  final String? otherSupplierName;
  final int versionNo;

  /// Etiket yoktu, `[Q-…]` referanslarıyla okundu.
  final bool byRefs;

  /// Belgede form bilgisi yok (sürüm: güncel).
  final bool noProps;
  final List<ReviewItem> items;

  /// Faýlsyz import (duşuşykdan): çeşmäniň ady.
  final String sourceTitle;
}

enum ReviewKind {
  /// Yeni cevap (önceden cevap yok).
  matched,

  /// Önceki cevaptan farklı: kullanıcı seçene kadar eski korunur.
  overwrite,

  /// Önceki cevapla aynı.
  same,

  /// Metin var ama türüne göre çözülemedi.
  ambiguous,

  /// Belgede cevap yok.
  missing,

  /// Belgedeki alan bu formda yok.
  unrecognized,
}

class ReviewItem {
  const ReviewItem({
    required this.kind,
    required this.question,
    required this.extra,
    required this.raw,
    this.ref,
    this.incoming,
    this.existing,
  });
  final ReviewKind kind;
  final FormQuestion? question;
  final bool extra;
  final String raw;
  final String? ref;

  /// Çözülen yeni cevap (belirsiz, eksik ve tanınmayanda null).
  final QuestionAnswer? incoming;
  final QuestionAnswer? existing;
}

String _norm(String s) => s.toLowerCase().trim();

const _yes = {'hawa', 'howa', 'ha', 'yes', 'y', 'да', '是', '是的', '有', '可以', 'evet', 'ok'};
const _no = {'ýok', 'yok', 'no', 'n', 'нет', '否', '不', '没有', '无', '不可以', 'hayır', 'hayir', 'ýo'};
const _na = {'n/a', 'na', 'degişli däl', 'degisli dal', 'неприменимо', 'не применимо', '不适用', 'не относится'};

final _sep = RegExp(r'^[\s,.;:!—–\-()]+');
final _numRe = RegExp(r'-?\d[\d  ]*(?:[.,]\d+)*');

double? _number(String token) {
  var t = token.replaceAll(RegExp(r'[\s  ]'), '');
  if (t.contains('.') && t.contains(',')) {
    t = t.replaceAll(',', '');
  } else if (RegExp(r'^-?\d{1,3}(,\d{3})+$').hasMatch(t)) {
    t = t.replaceAll(',', '');
  } else {
    t = t.replaceAll(',', '.');
  }
  return double.tryParse(t);
}

DateTime? _validDate(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final x = DateTime(y, m, d);
  return x.month == m && x.day == d ? x : null;
}

DateTime? _date(String s) {
  final t = s.trim();
  var m = RegExp(r'^(\d{1,2})[./\-](\d{1,2})[./\-](\d{4})$').firstMatch(t);
  if (m != null) return _validDate(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  m = RegExp(r'^(\d{4})[./\-年](\d{1,2})[./\-月](\d{1,2})日?$').firstMatch(t);
  if (m != null) return _validDate(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  return null;
}

/// Metni sorunun türüne göre cevaba çevirir; çözülemezse null (belirsiz).
QuestionAnswer? parseAnswer(FormQuestion q, String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final low = _norm(t);
  if (_na.contains(low.replaceAll(RegExp(r'[.!]+$'), ''))) return const QuestionAnswer(notApplicable: true);
  switch (q.type) {
    case AnswerType.yesNo:
      // ilk sözcük (ya da Çince ilk işaret) belirleyici; kalan not olur
      final m = RegExp(r'^([^\s,.;:!—–\-()]+)').firstMatch(low);
      final head = m?[1] ?? '';
      String rest() => t.substring(head.length).replaceFirst(_sep, '').trim();
      if (_yes.contains(head)) return QuestionAnswer(value: const YesNoValue(YesNo.yes), note: rest());
      if (_no.contains(head)) return QuestionAnswer(value: const YesNoValue(YesNo.no), note: rest());
      for (final w in [..._yes, ..._no]) {
        if (RegExp(r'^[一-鿿]').hasMatch(w) && low == w) {
          return QuestionAnswer(value: YesNoValue(_yes.contains(w) ? YesNo.yes : YesNo.no));
        }
      }
      return null;
    case AnswerType.number:
      final nums = _numRe.allMatches(t).toList();
      if (nums.length != 1) return null;
      final v = _number(nums.single[0]!);
      if (v == null) return null;
      var left = t.replaceFirst(nums.single[0]!, '');
      if (q.unit.isNotEmpty) left = left.replaceFirst(q.unit, '');
      left = left.replaceAll(RegExp(r'[\s.,;:]'), '');
      return QuestionAnswer(value: NumberValue(v, q.unit), note: left.isEmpty ? '' : t);
    case AnswerType.date:
      final d = _date(t);
      return d == null ? null : QuestionAnswer(value: DateValue(d));
    case AnswerType.singleChoice:
      final bare = _norm(t.replaceFirst(RegExp(r'^[☒☑✓✔✗■●*xX\-\s]+'), ''));
      for (final o in q.options) {
        if (_norm(o.label) == bare) return QuestionAnswer(value: ChoiceValue(o.id));
      }
      final inside = [for (final o in q.options) if (low.contains(_norm(o.label))) o];
      return inside.length == 1 ? QuestionAnswer(value: ChoiceValue(inside.single.id)) : null;
    case AnswerType.multiChoice:
      final inside = [for (final o in q.options) if (low.contains(_norm(o.label))) o.id];
      return inside.isEmpty ? null : QuestionAnswer(value: MultiChoiceValue(inside));
    case AnswerType.shortText || AnswerType.longText:
      return QuestionAnswer(value: TextValue(t));
  }
}

bool _sameAnswer(QuestionAnswer a, QuestionAnswer b) =>
    a.notApplicable == b.notApplicable && a.value == b.value && a.note == b.note;

/// Duşuşykdan geçirmek üçin syn sanawy: [items] — soragnama soragy, goşmaçamy, duşuşykdaky jogap.
/// Jogapsyz → `missing`; öňki jogap ýok → `matched`; deň (✓/✗ hem) → `same`; başga → `overwrite`.
/// Suratlar geçirilmeýär.
List<ReviewItem> buildVisitReview({
  required List<(FormQuestion, bool, QuestionAnswer)> items,
  required Map<String, QuestionAnswer> existing,
}) =>
    [
      for (final (q, extra, a) in items)
        () {
          final old = existing[q.id];
          final oldOrNull =
              old == null || old.status == AnswerStatus.unanswered && old.note.isEmpty && old.verdict == Verdict.none
                  ? null
                  : old;
          if (a.status == AnswerStatus.unanswered && a.note.isEmpty && a.verdict == Verdict.none) {
            return ReviewItem(kind: ReviewKind.missing, question: q, extra: extra, raw: '', existing: oldOrNull);
          }
          final incoming =
              QuestionAnswer(value: a.value, notApplicable: a.notApplicable, note: a.note, verdict: a.verdict);
          final kind = oldOrNull == null
              ? ReviewKind.matched
              : _sameAnswer(oldOrNull, incoming) && oldOrNull.verdict == incoming.verdict
                  ? ReviewKind.same
                  : ReviewKind.overwrite;
          return ReviewItem(kind: kind, question: q, extra: extra, raw: '', incoming: incoming, existing: oldOrNull);
        }(),
    ];

/// Form soruları + ek sorular için inceleme listesi; sonra tanınmayan alanlar.
List<ReviewItem> buildReview({
  required List<FormQuestion> questions,
  required List<FormQuestion> extras,
  required DocxAnswers doc,
  required Map<String, QuestionAnswer> existing,
}) {
  final all = [for (final q in questions) (q, false), for (final q in extras) (q, true)];
  String refOf(FormQuestion q) => questionRef(q.id).substring(3, questionRef(q.id).length - 1);
  final used = <RawAnswer>{};
  final out = <ReviewItem>[];
  for (final (q, extra) in all) {
    final raw = doc.answers.where((a) => a.questionId != null ? a.questionId == q.id : a.ref == refOf(q)).firstOrNull;
    if (raw != null) used.add(raw);
    final text = raw?.text ?? '';
    final old = existing[q.id];
    final oldOrNull = old == null || old.status == AnswerStatus.unanswered && old.note.isEmpty ? null : old;
    if (text.isEmpty) {
      out.add(ReviewItem(kind: ReviewKind.missing, question: q, extra: extra, raw: '', existing: oldOrNull));
      continue;
    }
    final parsed = parseAnswer(q, text);
    final kind = parsed == null
        ? ReviewKind.ambiguous
        : oldOrNull == null
            ? ReviewKind.matched
            : _sameAnswer(oldOrNull, parsed)
                ? ReviewKind.same
                : ReviewKind.overwrite;
    out.add(ReviewItem(kind: kind, question: q, extra: extra, raw: text, incoming: parsed, existing: oldOrNull));
  }
  for (final a in doc.answers) {
    if (used.contains(a) || a.text.isEmpty) continue;
    out.add(ReviewItem(kind: ReviewKind.unrecognized, question: null, extra: a.extra, raw: a.text, ref: a.ref));
  }
  return out;
}
