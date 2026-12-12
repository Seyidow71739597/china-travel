/// Satın alma raporlarının içeriği: denetleyiciden alınan anlık veri + arayüzün verdiği metinler →
/// Word blokları, Excel sayfaları, PowerPoint slaytları. Yalnız gerçek veri; eksik değer «—».
library;

import 'dart:typed_data';

import '../../models/procurement.dart';
import '../../models/qa.dart';
import '../comparison.dart';
import 'docx_report.dart';
import 'pptx_writer.dart';
import 'xlsx_writer.dart';

/// Raporlardaki sabit metinler ve biçimlendiriciler (arayüz dilinde; `ui/labels.dart` kurar).
class ReportText {
  const ReportText({
    required this.project,
    required this.refNo,
    required this.status,
    required this.deadline,
    required this.company,
    required this.line,
    required this.supplier,
    required this.version,
    required this.date,
    required this.requirements,
    required this.capacityTarget,
    required this.budget,
    required this.location,
    required this.answersTitle,
    required this.quoteTitle,
    required this.decisionTitle,
    required this.comparisonTitle,
    required this.overview,
    required this.question,
    required this.answer,
    required this.note,
    required this.attachments,
    required this.documents,
    required this.extras,
    required this.partial,
    required this.noGroup,
    required this.missing,
    required this.notAsked,
    required this.candidates,
    required this.technical,
    required this.prices,
    required this.capacity,
    required this.deliveryWarranty,
    required this.methodology,
    required this.ranking,
    required this.selected,
    required this.finalTitle,
    required this.totalScore,
    required this.rank,
    required this.missingInfo,
    required this.offer,
    required this.criterion,
    required this.weight,
    required this.direction,
    required this.higher,
    required this.lower,
    required this.noData,
    required this.noDecision,
    required this.decision,
    required this.winnerBadge,
    required this.noQuote,
    required this.quoteNumber,
    required this.quoteDate,
    required this.quoteValid,
    required this.quoteTotal,
    required this.quoteItems,
    required this.payment,
    required this.delivery,
    required this.warranty,
    required this.quoteNotes,
    required this.strengths,
    required this.weaknesses,
    required this.decisionNotes,
    required this.history,
    required this.scoreIncomplete,
    required this.evalIncomplete,
    required this.answerText,
    required this.money,
    required this.formatDate,
    required this.item,
    required this.statusLabel,
    required this.photos,
    required this.videos,
    required this.suppliersN,
    required this.scaleN,
    required this.decidedLines,
    required this.winner,
    required this.priceIn,
    required this.scoreLine,
    required this.priceLine,
    required this.reopened,
  });

  final String project, refNo, status, deadline, company, line, supplier, version, date;
  final String requirements, capacityTarget, budget, location;
  final String answersTitle, quoteTitle, decisionTitle, comparisonTitle, overview;
  final String question, answer, note, attachments, documents, extras, partial, noGroup, missing, notAsked;
  final String candidates, technical, prices, capacity, deliveryWarranty, methodology, ranking, selected, finalTitle;
  final String totalScore, rank, missingInfo, offer, criterion, weight, direction, higher, lower;
  final String noData, noDecision, decision, winnerBadge, noQuote;
  final String quoteNumber, quoteDate, quoteValid, quoteTotal, quoteItems, payment, delivery, warranty, quoteNotes;
  final String strengths, weaknesses, decisionNotes, history, scoreIncomplete, evalIncomplete;

  /// Cevabın okunur hâli (cevap yoksa «—»).
  final String Function(FormQuestion q, QuestionAnswer? a) answerText;
  final String Function(Money m) money;
  final String Function(DateTime d) formatDate;
  final String Function(QuoteItemKind k) item;
  final String Function(ProjectStatus s) statusLabel;
  final String Function(int n) photos, videos, suppliersN, scaleN;
  final String Function(int done, int total) decidedLines;
  final String Function(String name) winner;
  final String Function(String currency) priceIn;
  final String Function(String score) scoreLine;
  final String Function(String price) priceLine;
  final String Function(String date, String reason) reopened;
}

/// Bir hattın rapor anındaki verisi.
class LineReportData {
  const LineReportData({
    required this.line,
    required this.suppliers,
    required this.current,
    required this.versions,
    required this.comparison,
    required this.quotes,
    required this.prices,
    required this.evaluation,
    required this.result,
    required this.decision,
    required this.history,
  });
  final ProductionLine line;
  final List<Supplier> suppliers;
  final QuestionnaireVersion? current;

  /// Firma → karşılaştırılan soru formu sürümü.
  final Map<String, int?> versions;
  final Comparison comparison;

  /// Firma → en yeni teklif.
  final Map<String, Quotation?> quotes;

  /// Firma → karşılaştırılabilir fiyat (projenin para biriminde ya da hepsi aynı para birimindeyse).
  final Map<String, Money?> prices;
  final LineEvaluation evaluation;
  final EvalResult result;
  final LineDecision? decision;

  /// Bütün karar kayıtları, en yenisi önce.
  final List<LineDecision> history;
}

class ReportHeader {
  const ReportHeader({required this.company, required this.project, required this.date, this.logo});
  final CompanyProfile company;
  final Uint8List? logo;
  final ProcurementProject project;
  final DateTime date;

  String get contact =>
      [company.address, company.phone, company.email, company.website].where((x) => x.isNotEmpty).join(' · ');
}

class AnswersReportData {
  const AnswersReportData({
    required this.line,
    required this.supplier,
    required this.version,
    required this.extras,
    required this.answers,
    required this.documents,
    required this.docName,
  });
  final ProductionLine line;
  final Supplier supplier;
  final QuestionnaireVersion version;
  final List<FormQuestion> extras;
  final Map<String, QuestionAnswer> answers;

  /// Cevap kaydına bağlı belgelerin adları (doldurulan Word vb.).
  final List<String> documents;
  final String Function(String documentId) docName;
}

class QuoteReportData {
  const QuoteReportData({
    required this.line,
    required this.supplier,
    required this.quote,
    required this.documents,
    required this.media,
  });
  final ProductionLine line;
  final Supplier supplier;
  final Quotation quote;
  final List<String> documents;
  final List<AnswerAttachment> media;
}

// ---- ortak yardımcılar ----

const _dash = '—';

/// Ağırlıklı sonucun gösterimi (değerlendirme ekranıyla aynı: bir ondalık).
String fmtScore(double v) => v.toStringAsFixed(1);

String _supplierName(Supplier s) => [s.details.name, s.details.nameZh].where((x) => x.isNotEmpty).join(' / ');

String _qTitle(FormQuestion q) => q.unit.isEmpty ? q.title : '${q.title}, ${q.unit}';

String _cell(CompareRow r, String sid, ReportText t) {
  final c = r.cells[sid];
  return switch (c?.kind) {
    CellKind.answered => t.answerText(r.q, c!.answer),
    CellKind.missing => t.missing,
    _ => t.notAsked,
  };
}

bool _answered(QuestionAnswer? a) => a != null && a.status != AnswerStatus.unanswered;

String _or(String s) => s.trim().isEmpty ? _dash : s.trim();

String _nameOf(LineReportData d, String id) {
  for (final s in d.suppliers) {
    if (s.id == id) return s.details.name;
  }
  return '?';
}

/// Karşılaştırılabilir fiyatların para birimi (hepsi null ise boş).
String _priceCurrency(LineReportData d) =>
    d.prices.values.firstWhere((m) => m != null, orElse: () => null)?.currency ?? '';

/// Firmanın cevapsız (sorulan ama cevaplanmayan) soru sayısı.
int _missingCount(LineReportData d, String sid) => [
      ...d.comparison.common,
      ...d.comparison.partial,
    ].where((r) => r.cells[sid]?.kind == CellKind.missing).length;

/// Sıralama: sonucu olanlar yüksekten düşüğe, sonra diğerleri aday sırasıyla.
List<(int?, Supplier, double?)> _ranked(LineReportData d, Map<String, double?> totals) {
  final scored = [
    for (final s in d.suppliers)
      if (totals[s.id] != null) s
  ]..sort((a, b) => totals[b.id]!.compareTo(totals[a.id]!));
  return [
    for (final (i, s) in scored.indexed) (i + 1, s, totals[s.id]),
    for (final s in d.suppliers)
      if (totals[s.id] == null) (null, s, null),
  ];
}

ReportDoc _doc(ReportHeader h, String title, List<(String, String)> meta, List<ReportBlock> blocks) => ReportDoc(
      title: title,
      companyName: h.company.name,
      companyContact: h.contact,
      logo: h.logo,
      date: h.date,
      meta: meta,
      blocks: blocks,
    );

List<(String, String)> _projectMeta(ReportHeader h, ReportText t) => [
      (t.project, h.project.name),
      if (h.project.refNo.isNotEmpty) (t.refNo, h.project.refNo),
    ];

// ---- Word ----

/// C: bir firmanın cevapları (sorular, cevaplar, notlar, ekler, belgeler).
ReportDoc answersReport(ReportHeader h, AnswersReportData d, ReportText t) {
  String atts(QuestionAnswer? a) {
    if (a == null) return '';
    final p = a.attachments.where((x) => x.kind == AttachmentKind.photo).length;
    final v = a.attachments.where((x) => x.kind == AttachmentKind.video).length;
    return [
      if (p > 0) t.photos(p),
      if (v > 0) t.videos(v),
      for (final x in a.attachments)
        if (x.kind == AttachmentKind.document && x.documentId != null) d.docName(x.documentId!),
    ].join('\n');
  }

  var no = 0;
  List<String> row(FormQuestion q) {
    final a = d.answers[q.id];
    return [
      '${++no}. ${_qTitle(q)}',
      _answered(a) ? t.answerText(q, a) : t.missing,
      a?.note.trim() ?? '',
      atts(a),
    ];
  }

  final head = [t.question, t.answer, t.note, t.attachments];
  final blocks = <ReportBlock>[];
  final qs = d.version.questions;
  if (qs.any((q) => q.groupName.isNotEmpty)) {
    final groups = <String>[];
    for (final q in qs) {
      if (!groups.contains(q.groupName)) groups.add(q.groupName);
    }
    for (final g in groups) {
      blocks
        ..add(RHeading(g.isEmpty ? t.noGroup : g))
        ..add(RGrid([head, for (final q in qs.where((q) => q.groupName == g)) row(q)]));
    }
  } else if (qs.isNotEmpty) {
    blocks.add(RGrid([head, for (final q in qs) row(q)]));
  }
  if (d.extras.isNotEmpty) {
    blocks
      ..add(RHeading(t.extras))
      ..add(RGrid([head, for (final q in d.extras) row(q)]));
  }
  if (d.documents.isNotEmpty) {
    blocks
      ..add(RHeading(t.documents))
      ..add(RBullets(d.documents));
  }
  return _doc(
      h,
      t.answersTitle,
      [
        ..._projectMeta(h, t),
        (t.line, d.line.name),
        (t.supplier, _supplierName(d.supplier)),
        (t.version, '${d.version.no}'),
        (t.date, t.formatDate(h.date)),
      ],
      blocks);
}

/// D: bir teklif.
ReportDoc quoteReport(ReportHeader h, QuoteReportData d, ReportText t) {
  final q = d.quote;
  final total = q.totalPrice;
  final photos = d.media.where((x) => x.kind == AttachmentKind.photo).length;
  final videos = d.media.where((x) => x.kind == AttachmentKind.video).length;
  return _doc(h, t.quoteTitle, [
    ..._projectMeta(h, t),
    (t.line, d.line.name),
    (t.supplier, _supplierName(d.supplier)),
    if (q.number.isNotEmpty) (t.quoteNumber, q.number),
    if (q.date != null) (t.quoteDate, t.formatDate(q.date!)),
    if (q.validUntil != null) (t.quoteValid, t.formatDate(q.validUntil!)),
  ], [
    RHeading(t.quoteItems),
    RGrid([
      [t.quoteItems, t.offer],
      for (final e in q.items.entries) [t.item(e.key), t.money(e.value)],
      [t.quoteTotal, total == null ? _dash : t.money(total)],
    ]),
    for (final (label, text) in [
      (t.payment, q.payment),
      (t.delivery, q.delivery),
      (t.warranty, q.warranty),
      (t.quoteNotes, q.notes),
    ])
      if (text.trim().isNotEmpty) ...[RHeading(label), RText(text.trim())],
    if (d.documents.isNotEmpty) ...[RHeading(t.documents), RBullets(d.documents)],
    if (photos + videos > 0)
      RText([if (photos > 0) t.photos(photos), if (videos > 0) t.videos(videos)].join(' · '), muted: true),
  ]);
}

/// E: hattın kararı (kazanan, puan, fiyat, gerekçe, sıralama, ölçütler, geçmiş).
ReportDoc decisionReport(ReportHeader h, LineReportData d, ReportText t) {
  final dec = d.decision;
  final totals = dec?.totals ?? d.result.totals;
  final ev = d.evaluation;
  final blocks = <ReportBlock>[
    if (dec == null)
      RText(t.noDecision)
    else ...[
      RHeading(t.winner(_nameOf(d, dec.supplierId))),
      RBullets([
        dec.score == null || !dec.scoreComplete ? t.scoreIncomplete : t.scoreLine(fmtScore(dec.score!)),
        if (dec.price != null) t.priceLine(t.money(dec.price!)),
      ]),
      for (final (label, text) in [
        (t.strengths, dec.strengths),
        (t.weaknesses, dec.weaknesses),
        (t.decisionNotes, dec.notes),
      ])
        if (text.trim().isNotEmpty) ...[RHeading(label), RText(text.trim())],
    ],
    RHeading(t.ranking),
    RGrid([
      [t.rank, t.supplier, t.totalScore, t.offer],
      for (final (r, s, v) in _ranked(d, totals))
        [
          r == null ? _dash : '$r',
          s.details.name,
          v == null ? _dash : fmtScore(v),
          d.quotes[s.id]?.totalPrice == null ? t.noQuote : t.money(d.quotes[s.id]!.totalPrice!),
        ],
    ]),
    if (ev.criteria.isNotEmpty) ...[
      RHeading(t.methodology),
      RText(t.scaleN(ev.scale), muted: true),
      RGrid([
        [t.criterion, t.weight, for (final s in d.suppliers) s.details.name],
        for (final c in ev.criteria)
          [
            c.name,
            _num(c.weight),
            for (final s in d.suppliers) ev.scores[c.id]?[s.id]?.value.toString() ?? _dash,
          ],
      ]),
    ],
    if (d.history.any((x) => x.reopenedAt != null)) ...[
      RHeading(t.history),
      RBullets([
        for (final x in d.history)
          [
            t.formatDate(x.decidedAt),
            _nameOf(d, x.supplierId),
            if (x.reopenedAt != null) t.reopened(t.formatDate(x.reopenedAt!), x.reopenNote),
          ].join(' — '),
      ]),
    ],
  ];
  return _doc(
      h,
      t.decisionTitle,
      [
        ..._projectMeta(h, t),
        (t.line, d.line.name),
        if ((dec?.versionNo ?? d.current?.no) != null) (t.version, '${dec?.versionNo ?? d.current!.no}'),
        (t.date, t.formatDate(dec?.decidedAt ?? h.date)),
      ],
      blocks);
}

String _num(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

// ---- Excel ----

/// Proje özeti + hat başına bir sayfa. Sayılar sayı hücresi olarak kalır.
List<XlsxSheet> comparisonSheets(ReportHeader h, List<LineReportData> lines, ReportText t) {
  final p = h.project;
  final overview = <List<Object?>>[
    [t.comparisonTitle],
    [t.project, p.name],
    if (p.refNo.isNotEmpty) [t.refNo, p.refNo],
    [t.status, t.statusLabel(p.status)],
    if (p.deadline != null) [t.deadline, t.formatDate(p.deadline!)],
    if (h.company.name.isNotEmpty) [t.company, h.company.name],
    [t.date, t.formatDate(h.date)],
    [],
  ];
  final headRow = overview.length;
  overview.add([t.line, t.candidates, t.version, t.decision, t.totalScore, t.offer]);
  for (final d in lines) {
    final dec = d.decision;
    final price = dec == null ? null : (dec.price ?? d.quotes[dec.supplierId]?.totalPrice);
    overview.add([
      d.line.name,
      d.suppliers.length,
      d.current?.no,
      dec == null ? t.noDecision : _nameOf(d, dec.supplierId),
      dec?.score == null ? null : _round1(dec!.score!),
      price == null ? null : t.money(price),
    ]);
  }
  return [
    XlsxSheet(
      name: t.overview,
      rows: overview,
      boldRows: {0, headRow},
      colWidths: const [34, 22, 16, 28, 14, 20],
    ),
    for (final d in lines) _lineSheet(d, t),
  ];
}

double _round1(double v) => (v * 10).round() / 10;

XlsxSheet _lineSheet(LineReportData d, ReportText t) {
  final ids = [for (final s in d.suppliers) s.id];
  final rows = <List<Object?>>[
    [t.question, for (final s in d.suppliers) s.details.name],
    [t.version, for (final id in ids) d.versions[id]],
  ];
  final bold = <int>{};
  void section(String title) {
    bold.add(rows.length);
    rows.add([title]);
  }

  List<Object?> qRow(CompareRow r) => [
        _qTitle(r.q),
        for (final id in ids)
          r.q.type == AnswerType.number && r.numbers[id] != null && r.cells[id]?.kind == CellKind.answered
              ? r.numbers[id]
              : _cell(r, id, t),
      ];
  rows.addAll(d.comparison.common.map(qRow));
  if (d.comparison.partial.isNotEmpty) {
    section(t.partial);
    rows.addAll(d.comparison.partial.map(qRow));
  }

  section(t.quoteTitle);
  String field(String id, String Function(Quotation q) f) {
    final q = d.quotes[id];
    return q == null ? t.noQuote : _or(f(q));
  }

  rows.add([
    t.offer,
    for (final id in ids) d.quotes[id]?.totalPrice == null ? t.noQuote : t.money(d.quotes[id]!.totalPrice!)
  ]);
  final cur = _priceCurrency(d);
  if (cur.isNotEmpty) rows.add([t.priceIn(cur), for (final id in ids) d.prices[id]?.amount]);
  rows
    ..add([t.delivery, for (final id in ids) field(id, (q) => q.delivery)])
    ..add([t.warranty, for (final id in ids) field(id, (q) => q.warranty)])
    ..add([t.payment, for (final id in ids) field(id, (q) => q.payment)])
    ..add([
      t.quoteValid,
      for (final id in ids) field(id, (q) => q.validUntil == null ? '' : t.formatDate(q.validUntil!)),
    ]);

  final ev = d.evaluation;
  if (ev.criteria.isNotEmpty) {
    section('${t.methodology} (${t.scaleN(ev.scale)})');
    for (final c in ev.criteria) {
      rows.add(['${c.name} (${_num(c.weight)}%)', for (final id in ids) ev.scores[c.id]?[id]?.value]);
    }
  }
  final ranks = {for (final (r, s, _) in _ranked(d, d.result.totals)) s.id: r};
  bold.add(rows.length);
  rows
    ..add([t.totalScore, for (final id in ids) d.result.totals[id] == null ? null : _round1(d.result.totals[id]!)])
    ..add([t.rank, for (final id in ids) ranks[id]])
    ..add([t.missingInfo, for (final id in ids) _missingCount(d, id)]);
  final dec = d.decision;
  if (dec != null) rows.add([t.decision, for (final id in ids) id == dec.supplierId ? t.winnerBadge : null]);
  return XlsxSheet(
    name: d.line.name,
    rows: rows,
    headerRows: 1,
    boldRows: bold,
    colWidths: [40, for (final _ in ids) 24],
  );
}

// ---- PowerPoint ----

const _maxCols = 4, _maxRows = 10;

/// Tablo slaytları: [fixed] sabit sütundan sonraki sütunlar 4'erli, satırlar 10'arlı bölünür.
List<PptxSlide> _tables(String title, List<String> head, List<List<String>> rows,
    {int? fixed, String note = '', String empty = ''}) {
  if (rows.isEmpty) {
    return [PptxSlide(title: title, bullets: [empty], note: note)];
  }
  final f = fixed ?? head.length;
  final colChunks = <List<int>>[];
  final rest = [for (var c = f; c < head.length; c++) c];
  if (rest.isEmpty) {
    colChunks.add(const []);
  } else {
    for (var i = 0; i < rest.length; i += _maxCols) {
      colChunks.add(rest.sublist(i, i + _maxCols > rest.length ? rest.length : i + _maxCols));
    }
  }
  final rowChunks = [
    for (var i = 0; i < rows.length; i += _maxRows)
      rows.sublist(i, i + _maxRows > rows.length ? rows.length : i + _maxRows),
  ];
  final n = colChunks.length * rowChunks.length;
  var k = 0;
  return [
    for (final cols in colChunks)
      for (final part in rowChunks)
        PptxSlide(
          title: n > 1 ? '$title (${++k}/$n)' : title,
          note: note,
          table: [
            for (final r in [head, ...part])
              [
                for (var c = 0; c < f; c++) c < r.length ? r[c] : '',
                for (final c in cols) c < r.length ? r[c] : '',
              ],
          ],
        ),
  ];
}

/// Yönetim sunumu: kapak, proje özeti, hat başına 8 bölüm, seçilen firmalar, son karar ve öneriler.
/// [lineOnly] verilirse kapak o hattın adını taşır.
List<PptxSlide> presentation(ReportHeader h, List<LineReportData> lines, ReportText t, {bool lineOnly = false}) {
  final p = h.project;
  final slides = <PptxSlide>[
    PptxSlide.cover(
      title: lineOnly && lines.isNotEmpty ? lines.first.line.name : p.name,
      subtitle: [
        if (lineOnly) p.name,
        h.company.name,
        if (p.refNo.isNotEmpty) p.refNo,
        t.formatDate(h.date),
      ].where((x) => x.isNotEmpty).join('\n'),
    ),
    PptxSlide(
      title: t.overview,
      bullets: [
        '${t.project}: ${p.name}',
        '${t.status}: ${t.statusLabel(p.status)}',
        if (p.refNo.isNotEmpty) '${t.refNo}: ${p.refNo}',
        if (p.deadline != null) '${t.deadline}: ${t.formatDate(p.deadline!)}',
        t.suppliersN({for (final d in lines) ...d.suppliers.map((s) => s.id)}.length),
        t.decidedLines(lines.where((d) => d.decision != null).length, lines.length),
      ],
      table: lines.isEmpty
          ? const []
          : [
              [t.line, t.candidates, t.version, t.decision],
              for (final d in lines)
                [
                  d.line.name,
                  '${d.suppliers.length}',
                  d.current == null ? _dash : '${d.current!.no}',
                  d.decision == null ? t.noDecision : _nameOf(d, d.decision!.supplierId),
                ],
            ],
    ),
  ];

  for (final d in lines) {
    final ln = d.line;
    final names = [for (final s in d.suppliers) s.details.name];
    final ids = [for (final s in d.suppliers) s.id];
    final allRows = [...d.comparison.common, ...d.comparison.partial];
    List<List<String>> matrix(bool numeric) => [
          for (final r in allRows)
            if ((r.q.type == AnswerType.number) == numeric) [_qTitle(r.q), for (final id in ids) _cell(r, id, t)],
        ];
    String priceOf(String id) {
      final m = d.quotes[id]?.totalPrice;
      return m == null ? t.noQuote : t.money(m);
    }

    final cur = _priceCurrency(d);
    final ev = d.evaluation;
    slides
      ..add(PptxSlide(
        title: ln.name,
        note: ln.description,
        bullets: [
          if (ln.requirements.isNotEmpty) '${t.requirements}: ${ln.requirements}',
          if (ln.capacity.isNotEmpty) '${t.capacityTarget}: ${ln.capacity}',
          if (ln.budget != null) '${t.budget}: ${t.money(Money(ln.budget!, ln.currency))}',
          t.suppliersN(d.suppliers.length),
          if (d.current != null) '${t.version}: ${d.current!.no}',
        ],
      ))
      ..addAll(_tables(
        '${t.candidates} — ${ln.name}',
        [t.supplier, t.location, t.version, t.offer],
        [
          for (final s in d.suppliers)
            [
              _supplierName(s),
              _or([s.details.city, s.details.country].where((x) => x.isNotEmpty).join(', ')),
              d.versions[s.id] == null ? _dash : '${d.versions[s.id]}',
              priceOf(s.id),
            ],
        ],
        empty: t.noData,
      ))
      ..addAll(_tables('${t.technical} — ${ln.name}', [t.question, ...names], matrix(false), fixed: 1, empty: t.noData))
      ..addAll(_tables(
        '${t.prices} — ${ln.name}',
        [t.supplier, t.offer, if (cur.isNotEmpty) t.priceIn(cur), t.quoteValid],
        [
          for (final s in d.suppliers)
            [
              s.details.name,
              priceOf(s.id),
              if (cur.isNotEmpty) d.prices[s.id] == null ? _dash : t.money(d.prices[s.id]!),
              d.quotes[s.id]?.validUntil == null ? _dash : t.formatDate(d.quotes[s.id]!.validUntil!),
            ],
        ],
        empty: t.noData,
      ))
      ..addAll(_tables('${t.capacity} — ${ln.name}', [t.question, ...names], matrix(true), fixed: 1, empty: t.noData))
      ..addAll(_tables(
        '${t.deliveryWarranty} — ${ln.name}',
        [t.supplier, t.delivery, t.warranty, t.payment],
        [
          for (final s in d.suppliers)
            [
              s.details.name,
              _or(d.quotes[s.id]?.delivery ?? ''),
              _or(d.quotes[s.id]?.warranty ?? ''),
              _or(d.quotes[s.id]?.payment ?? ''),
            ],
        ],
        empty: t.noData,
      ))
      ..addAll(ev.criteria.isEmpty
          ? [
              PptxSlide(title: '${t.methodology} — ${ln.name}', bullets: [t.noData])
            ]
          : _tables(
              '${t.methodology} — ${ln.name}',
              [t.criterion, t.weight, t.direction],
              [
                for (final c in ev.criteria)
                  [c.name, _num(c.weight), c.direction == ScoreDirection.higher ? t.higher : t.lower],
              ],
              note: t.scaleN(ev.scale),
            ))
      ..addAll(_tables(
        '${t.ranking} — ${ln.name}',
        [t.rank, t.supplier, t.totalScore, t.offer],
        [
          for (final (r, s, v) in _ranked(d, d.result.totals))
            [r == null ? _dash : '$r', s.details.name, v == null ? _dash : fmtScore(v), priceOf(s.id)],
        ],
        note: d.result.complete ? '' : t.evalIncomplete,
        empty: t.noData,
      ));
  }

  String scoreOf(LineDecision dec) =>
      dec.score == null || !dec.scoreComplete ? t.scoreIncomplete : t.scoreLine(fmtScore(dec.score!));
  slides
    ..addAll(_tables(
      t.selected,
      [t.line, t.supplier, t.totalScore, t.offer, t.date],
      [
        for (final d in lines)
          if (d.decision case final dec?)
            [
              d.line.name,
              _nameOf(d, dec.supplierId),
              dec.score == null ? _dash : fmtScore(dec.score!),
              dec.price == null ? _dash : t.money(dec.price!),
              t.formatDate(dec.decidedAt),
            ]
          else
            [d.line.name, t.noDecision, _dash, _dash, _dash],
      ],
      empty: t.noData,
    ))
    ..add(PptxSlide(
      title: t.finalTitle,
      bullets: lines.isEmpty
          ? [t.noData]
          : [
              for (final d in lines)
                if (d.decision case final dec?)
                  [
                    '${d.line.name}: ${t.winner(_nameOf(d, dec.supplierId))}',
                    scoreOf(dec),
                    if (dec.price != null) t.priceLine(t.money(dec.price!)),
                    if (dec.notes.trim().isNotEmpty) dec.notes.trim(),
                  ].join(' · ')
                else
                  '${d.line.name}: ${t.noDecision}',
            ],
    ));
  return slides;
}
