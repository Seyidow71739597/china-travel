import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../models/qa.dart';
import '../../services/comparison.dart';
import '../../state/app_controller.dart';
import '../files/document_viewer.dart';
import '../files/file_format.dart';
import '../files/media_widgets.dart';
import '../labels.dart';
import '../theme.dart';

enum _Filter { all, differs, missing }

/// Liniýanyň üpjünçilerini ýanaşyk deňeşdirmek: soragnama jogaplary we täjirçilik teklibi aýratyn.
/// Jogap ýok «Jogap ýok» bolup görünýär (hiç haçan 0 ýa-da «Ýok» däl).
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key, required this.lineId});
  final String lineId;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  static const _labelW = 150.0, _cellW = 150.0;
  _Filter filter = _Filter.all;

  /// Tertip: sorag id-si ýa-da «price»; [asc] artýan.
  String? sortKey;
  bool asc = true;

  void _toggleSort(String key) => setState(() {
        if (sortKey != key) {
          sortKey = key;
          asc = true;
        } else if (asc) {
          asc = false;
        } else {
          sortKey = null;
        }
      });

  List<String> _order(List<String> ids, Map<String, double?> values) {
    final known = [
      for (final s in ids)
        if (values[s] != null) s
    ]..sort((a, b) => asc ? values[a]!.compareTo(values[b]!) : values[b]!.compareTo(values[a]!));
    return [
      ...known,
      for (final s in ids)
        if (values[s] == null) s
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final app = context.watch<AppController>();
    final proc = app.procurement;
    final line = proc.lineById(widget.lineId);
    if (line == null) return const Scaffold();
    final project = proc.projectById(line.projectId);
    final cmp = proc.comparison(line.id);
    final prices = proc.comparedPrices(line.id);
    final target = project?.compareCurrency ?? '';
    final names = {for (final s in proc.candidates(line.id)) s.id: s.details.name};
    final quotes = {for (final s in cmp.supplierIds) s: proc.latestQuote(line.id, s)};
    final text = Theme.of(context).textTheme;

    final allRows = [...cmp.common, ...cmp.partial];
    final sortRow = allRows.where((r) => r.q.id == sortKey).firstOrNull;
    final ids = switch (sortKey) {
      'price' => _order(cmp.supplierIds, {for (final e in prices.entries) e.key: e.value?.amount}),
      _ when sortRow != null => _order(cmp.supplierIds, sortRow.numbers),
      _ => cmp.supplierIds,
    };
    bool shown(CompareRow r) => switch (filter) {
          _Filter.all => true,
          _Filter.differs => r.differs,
          _Filter.missing => r.hasMissing,
        };
    final common = cmp.common.where(shown).toList();
    final partial = cmp.partial.where(shown).toList();
    final priceSortable = prices.values.where((m) => m != null).length > 1;

    Widget sortButton(String key) => IconButton(
          key: ValueKey('cmp-sort-$key'),
          visualDensity: VisualDensity.compact,
          icon: Icon(
            sortKey != key
                ? LucideIcons.arrowUpDown
                : asc
                    ? LucideIcons.arrowUpNarrowWide
                    : LucideIcons.arrowDownWideNarrow,
            size: 16,
            color: sortKey == key ? kBlue : kGrey,
          ),
          onPressed: () => _toggleSort(key),
        );

    Widget row(Widget label, List<Widget> cells, {Color? color}) => Container(
          decoration: BoxDecoration(color: color, border: const Border(bottom: BorderSide(color: kBorder))),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(width: _labelW, child: Padding(padding: const EdgeInsets.all(8), child: label)),
              for (final c in cells)
                Container(
                  width: _cellW,
                  decoration: const BoxDecoration(border: Border(left: BorderSide(color: kBorder))),
                  padding: const EdgeInsets.all(8),
                  child: c,
                ),
            ]),
          ),
        );

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
          child: Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: kBlue)),
        );

    Widget plain(String s, {bool grey = false}) => Text(s,
        style: text.bodyMedium?.copyWith(color: grey ? kGrey : null, fontStyle: grey ? FontStyle.italic : null));

    Widget questionRow(CompareRow r) {
      final q = r.q;
      return row(
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.title, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              if (q.type == AnswerType.number && !r.numeric)
                Text(l.cmpUnitsDiffer, style: text.bodySmall?.copyWith(color: const Color(0xFFF59E0B))),
            ]),
          ),
          if (r.numeric && r.numbers.values.where((v) => v != null).length > 1) sortButton(q.id),
        ]),
        [for (final s in ids) _Cell(row: r, supplierId: s, supplierName: names[s] ?? '')],
      );
    }

    final itemKinds = [
      for (final k in QuoteItemKind.values)
        if (quotes.values.any((q) => q?.items[k] != null)) k,
    ];
    String? quoteText(String s, String Function(Quotation q) f) {
      final q = quotes[s];
      if (q == null) return null;
      final v = f(q).trim();
      return v.isEmpty ? '—' : v;
    }

    Widget quoteRow(String label, String Function(Quotation q) f) => row(
          Text(label, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          [
            for (final s in ids)
              if (quoteText(s, f) case final v?) Text(v) else plain(l.cmpNoQuote, grey: true),
          ],
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.cmpTitle)),
      body: cmp.supplierIds.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l.cmpNoSuppliers, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
            )
          : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Wrap(spacing: 8, children: [
                  for (final (f, label, key) in [
                    (_Filter.all, l.cmpFilterAll, 'cmp-f-all'),
                    (_Filter.differs, l.cmpFilterDiff, 'cmp-f-diff'),
                    (_Filter.missing, l.cmpFilterMissing, 'cmp-f-missing'),
                  ])
                    ChoiceChip(
                      key: ValueKey(key),
                      label: Text(label),
                      selected: filter == f,
                      onSelected: (_) => setState(() => filter = f),
                    ),
                ]),
              ),
              if (cmp.mixedVersions)
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  color: const Color(0xFFFFF7ED),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(spacing: 10, children: [
                      const Icon(LucideIcons.gitCompare, color: Color(0xFFF59E0B), size: 20),
                      Expanded(child: Text(l.cmpMixed)),
                    ]),
                  ),
                ),
              // giň tablisa: keseligine süýşýär
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Card(
                  margin: const EdgeInsets.only(top: 8),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: _labelW + _cellW * ids.length,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      row(
                        Text(l.cmpQuestion, style: text.labelLarge?.copyWith(color: kGrey)),
                        [
                          for (final s in ids)
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(names[s] ?? '', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                              if (cmp.mixedVersions)
                                Text(
                                    proc.compareVersion(line.id, s) == null
                                        ? '—'
                                        : l.formVersionN(proc.compareVersion(line.id, s)!.no),
                                    style: text.bodySmall?.copyWith(color: kGrey)),
                            ]),
                        ],
                        color: kIconBg,
                      ),
                      if (common.isEmpty && partial.isEmpty)
                        Padding(padding: const EdgeInsets.all(16), child: plain(l.cmpNoRows, grey: true)),
                      if (common.isNotEmpty) ...[section(l.cmpCommon), for (final r in common) questionRow(r)],
                      if (partial.isNotEmpty) ...[section(l.cmpPartial), for (final r in partial) questionRow(r)],
                      section(l.cmpCommercial),
                      quoteRow(l.qtNumber, (q) => [q.number, if (q.date != null) formatDate(q.date!)].join(' · ')),
                      row(
                        Text(l.qtTotal, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        [
                          for (final s in ids)
                            if (quotes[s] == null)
                              plain(l.cmpNoQuote, grey: true)
                            else
                              Text(quotes[s]!.totalPrice == null ? '—' : formatMoney(quotes[s]!.totalPrice!)),
                        ],
                      ),
                      if (target.isNotEmpty)
                        row(
                          Row(children: [
                            Expanded(
                              child: Text(l.cmpPriceIn(target),
                                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                            ),
                            if (priceSortable) sortButton('price'),
                          ]),
                          [
                            for (final s in ids)
                              if (quotes[s]?.totalPrice == null)
                                plain('—', grey: true)
                              else if (prices[s] == null)
                                plain(l.cmpNoRate, grey: true)
                              else
                                Text(formatMoney(prices[s]!), style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      for (final k in itemKinds)
                        quoteRow(quoteItemLabel(l, k), (q) => q.items[k] == null ? '' : formatMoney(q.items[k]!)),
                      quoteRow(l.qtValid, (q) => q.validUntil == null ? '' : formatDate(q.validUntil!)),
                      quoteRow(l.qtPayment, (q) => q.payment),
                      quoteRow(l.qtDelivery, (q) => q.delivery),
                      quoteRow(l.qtWarranty, (q) => q.warranty),
                      row(
                        Text(l.qtDocs, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        [
                          for (final s in ids)
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              for (final id in quotes[s]?.documentIds ?? const <String>[])
                                if (app.library.byId(id) case final d?)
                                  InkWell(
                                    onTap: () => openDocument(context, d),
                                    child: Text(d.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: kBlue, decoration: TextDecoration.underline)),
                                  ),
                            ]),
                        ],
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
    );
  }
}

/// Jogap öýjügi: Hawa/Ýok nyşan bilen, uzyn tekst gysga (basylsa doly), bellik we goşundy nyşanlary.
class _Cell extends StatelessWidget {
  const _Cell({required this.row, required this.supplierId, required this.supplierName});
  final CompareRow row;
  final String supplierId;
  final String supplierName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final c = row.cells[supplierId]!;
    final grey = text.bodyMedium?.copyWith(color: kGrey, fontStyle: FontStyle.italic);
    if (c.kind == CellKind.notAsked) return Text(l.cmpNotAsked, style: grey);
    if (c.kind == CellKind.missing) {
      return Text(l.cmpMissing, style: grey?.copyWith(color: const Color(0xFFF59E0B)));
    }
    final a = c.answer!;
    final value = formAnswerText(l, row.q, a);
    final icon = switch (a.value) {
      _ when a.notApplicable => null,
      YesNoValue(value: YesNo.yes) => const Icon(LucideIcons.circleCheck, size: 18, color: Color(0xFF10B981)),
      YesNoValue(value: YesNo.no) => const Icon(LucideIcons.circleX, size: 18, color: Color(0xFFDC2626)),
      _ => null,
    };
    return InkWell(
      key: ValueKey('cmp-cell-${row.q.id}-$supplierId'),
      onTap: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(row.q.title),
          content: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(supplierName, style: text.labelLarge?.copyWith(color: kGrey)),
              const SizedBox(height: 8),
              SelectableText(value),
              if (a.note.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(l.answerNote, style: text.labelLarge?.copyWith(color: kGrey)),
                SelectableText(a.note),
              ],
              if (a.attachments.any((x) => x.isMedia)) ...[
                const SizedBox(height: 12),
                SizedBox(width: 280, child: MediaStrip(items: a.attachments)),
              ],
              for (final x in a.attachments)
                if (x.kind == AttachmentKind.document)
                  if (context.read<AppController>().library.byId(x.documentId ?? '') case final d?)
                    TextButton.icon(
                      onPressed: () => openDocument(context, d),
                      icon: const Icon(LucideIcons.fileText, size: 16),
                      label: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
            ]),
          ),
          actions: [
            TextButton(
                key: const ValueKey('cmp-cell-close'), onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
          ],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
          if (icon != null) icon,
          Expanded(
            child: Text(value,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: a.notApplicable ? text.bodyMedium?.copyWith(color: kGrey) : null),
          ),
        ]),
        if (a.note.isNotEmpty || a.attachments.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(spacing: 6, children: [
              if (a.note.isNotEmpty) const Icon(LucideIcons.stickyNote, size: 14, color: kGrey),
              if (a.attachments.isNotEmpty) ...[
                const Icon(LucideIcons.paperclip, size: 14, color: kGrey),
                Text('${a.attachments.length}', style: text.bodySmall?.copyWith(color: kGrey)),
              ],
            ]),
          ),
      ]),
    );
  }
}
