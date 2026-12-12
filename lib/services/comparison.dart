import '../models/procurement.dart';
import '../models/qa.dart';

// ---- Para birimi ----

/// [m]'yi [target] para birimine çevirir (elle kurla: 1 X = rates[X] × target). Çevrilemezse null.
Money? convertMoney(Money m, String target, Map<String, double> rates) {
  if (target.isEmpty) return null;
  if (m.currency == target) return m;
  final r = rates[m.currency];
  return r == null || r <= 0 ? null : Money(m.amount * r, target);
}

/// Karşılaştırılabilir fiyatlar. [target] boşsa yalnız hepsi aynı para birimindeyse; farklı para birimleri
/// kur olmadan asla aynı sayılmaz (karşılaştırılamayan → null).
Map<String, Money?> comparablePrices(Map<String, Money?> prices, String target, Map<String, double> rates) {
  if (target.isEmpty) {
    final currencies = {
      for (final m in prices.values)
        if (m != null) m.currency
    };
    return {for (final e in prices.entries) e.key: currencies.length == 1 ? e.value : null};
  }
  return {for (final e in prices.entries) e.key: e.value == null ? null : convertMoney(e.value!, target, rates)};
}

// ---- Karşılaştırma ----

/// Hücre: firmaya sorulmadı (sürümünde yok), cevapsız ya da cevaplı («degişli däl» de cevaptır).
enum CellKind { notAsked, missing, answered }

class CompareCell {
  const CompareCell(this.kind, [this.answer]);
  final CellKind kind;
  final QuestionAnswer? answer;
}

class CompareRow {
  const CompareRow({
    required this.q,
    required this.cells,
    required this.numeric,
    required this.numbers,
    required this.differs,
    required this.hasMissing,
  });
  final FormQuestion q;
  final Map<String, CompareCell> cells;

  /// Sayı sorusu ve bütün cevaplar aynı birimde: sayısal sıralanabilir.
  final bool numeric;

  /// Firma → sayı (yoksa null).
  final Map<String, double?> numbers;
  final bool differs;
  final bool hasMissing;
}

class Comparison {
  const Comparison(
      {required this.supplierIds, required this.common, required this.partial, required this.mixedVersions});
  final List<String> supplierIds;

  /// Bütün firmalara sorulan sorular.
  final List<CompareRow> common;

  /// Yalnız bazı firmaların sürümünde olan sorular.
  final List<CompareRow> partial;
  final bool mixedVersions;
}

double? answerNumber(QuestionAnswer? a) => switch (a) {
      QuestionAnswer(notApplicable: false, value: NumberValue(:final value)) => value,
      _ => null,
    };

/// Firmaların cevap verdiği sürümlere göre satırlar. Soru kimliği sürümler arasında aynıdır; başlık en yeni
/// sürümden alınır. Ek (firmaya özel) sorular ortak karşılaştırmaya girmez.
Comparison buildComparison({
  required List<String> supplierIds,
  required Map<String, QuestionnaireVersion?> versions,
  required Map<String, Map<String, QuestionAnswer>> answers,
}) {
  final byNo = <int, QuestionnaireVersion>{
    for (final s in supplierIds)
      if (versions[s] case final v?) v.no: v,
  };
  final questions = <String, FormQuestion>{};
  for (final no in byNo.keys.toList()..sort()) {
    for (final q in byNo[no]!.questions) {
      questions[q.id] = q;
    }
  }
  final asked = {
    for (final s in supplierIds) s: {for (final q in versions[s]?.questions ?? const <FormQuestion>[]) q.id},
  };
  final common = <CompareRow>[], partial = <CompareRow>[];
  for (final q in questions.values) {
    final cells = <String, CompareCell>{};
    for (final s in supplierIds) {
      final a = answers[s]?[q.id];
      cells[s] = !asked[s]!.contains(q.id)
          ? const CompareCell(CellKind.notAsked)
          : a == null || a.status == AnswerStatus.unanswered
              ? const CompareCell(CellKind.missing)
              : CompareCell(CellKind.answered, a);
    }
    final answered = [
      for (final c in cells.values)
        if (c.kind == CellKind.answered) c.answer!
    ];
    final units = {
      for (final a in answered)
        if (answerNumber(a) != null) (a.value as NumberValue).unit.trim().toLowerCase(),
    };
    final row = CompareRow(
      q: q,
      cells: cells,
      numeric: q.type == AnswerType.number && units.length <= 1,
      numbers: {for (final s in supplierIds) s: answerNumber(cells[s]!.answer)},
      differs: {for (final a in answered) '${a.notApplicable}|${a.value?.toJson()}'}.length > 1,
      hasMissing: cells.values.any((c) => c.kind == CellKind.missing),
    );
    (supplierIds.every((s) => asked[s]!.contains(q.id)) ? common : partial).add(row);
  }
  return Comparison(
    supplierIds: supplierIds,
    common: common,
    partial: partial,
    mixedVersions: {for (final s in supplierIds) versions[s]?.no}.length > 1,
  );
}

// ---- Ağırlıklı değerlendirme ----

class EvalResult {
  const EvalResult({
    required this.weightSum,
    required this.weightsOk,
    required this.complete,
    required this.totals,
    required this.missing,
    required this.ranking,
  });
  final double weightSum;

  /// Ölçüt var, ağırlıklar negatif değil ve toplam 100.
  final bool weightsOk;

  /// Ağırlıklar doğru ve bütün firmaların bütün puanları var.
  final bool complete;

  /// Firma → ağırlıklı sonuç (0–100); ağırlıklar yanlışsa ya da puan eksikse null (eksik puan 0 sayılmaz).
  final Map<String, double?> totals;

  /// Firma → eksik puan sayısı.
  final Map<String, int> missing;

  /// Sonucu olan firmalar, yüksekten düşüğe.
  final List<String> ranking;
}

EvalResult evaluate(LineEvaluation e, List<String> supplierIds) {
  final sum = e.criteria.fold<double>(0, (s, c) => s + c.weight);
  final ok = e.criteria.isNotEmpty && e.criteria.every((c) => c.weight >= 0) && (sum - 100).abs() < 1e-6;
  Score? score(String c, String s) {
    final x = e.scores[c]?[s];
    return x == null || x.value < 1 || x.value > e.scale ? null : x;
  }

  final missing = {
    for (final s in supplierIds) s: e.criteria.where((c) => score(c.id, s) == null).length,
  };
  final totals = <String, double?>{
    for (final s in supplierIds)
      s: ok && missing[s] == 0
          ? e.criteria.fold<double>(0, (t, c) => t + c.weight * score(c.id, s)!.value / e.scale)
          : null,
  };
  final ranking = [
    for (final s in supplierIds)
      if (totals[s] != null) s
  ]..sort((a, b) => totals[b]!.compareTo(totals[a]!));
  return EvalResult(
    weightSum: sum,
    weightsOk: ok,
    complete: ok && supplierIds.isNotEmpty && missing.values.every((m) => m == 0),
    totals: totals,
    missing: missing,
    ranking: ranking,
  );
}

/// Bağlı değerlerden doğrusal puan önerisi: en iyi değer ölçeğin üstü, en kötüsü 1; hepsi eşitse üst.
/// Değeri olmayan firmaya öneri yok.
Map<String, int> suggestScores(Map<String, double?> values, ScoreDirection dir, int scale) {
  final known = {
    for (final e in values.entries)
      if (e.value != null) e.key: e.value!
  };
  if (known.isEmpty) return const {};
  final lo = known.values.reduce((a, b) => a < b ? a : b);
  final hi = known.values.reduce((a, b) => a > b ? a : b);
  if (hi == lo) return {for (final s in known.keys) s: scale};
  return {
    for (final e in known.entries)
      e.key: (1 + (scale - 1) * (dir == ScoreDirection.higher ? e.value - lo : hi - e.value) / (hi - lo)).round(),
  };
}
