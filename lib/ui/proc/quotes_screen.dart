import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../files/attachment_tile.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../qa/qa_widgets.dart';
import '../files/media_widgets.dart';
import '../theme.dart';
import 'reports_ui.dart';

/// Üpjünçiniň bu liniýadaky baha teklipleri.
class QuotesScreen extends StatelessWidget {
  const QuotesScreen({super.key, required this.lineId, required this.supplierId});
  final String lineId;
  final String supplierId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = proc.lineById(lineId);
    final supplier = proc.supplierById(supplierId);
    if (line == null || supplier == null) return const Scaffold();
    final locked = proc.isProjectLocked(line.projectId);
    final list = proc.quotes(lineId, supplierId);
    final text = Theme.of(context).textTheme;
    void open(String? id) => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => QuoteEditorScreen(lineId: lineId, supplierId: supplierId, quoteId: id)));
    return Scaffold(
      appBar: AppBar(title: Text(l.qtTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              Text(supplier.details.name, style: text.titleMedium),
              if (!locked)
                FilledButton.tonalIcon(
                  key: const ValueKey('qt-add'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () => open(null),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l.qtAdd),
                ),
            ]),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l.qtEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ),
        for (final q in list)
          Card(
            margin: const EdgeInsets.only(top: 8),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: ValueKey('qt-${q.id}'),
              leading: const Icon(LucideIcons.receipt, color: kBlue),
              title: Text(q.number.isEmpty ? l.qtEdit : q.number),
              subtitle: Text([
                if (q.date != null) formatDate(q.date!),
                q.totalPrice == null ? '—' : formatMoney(q.totalPrice!),
              ].join(' · ')),
              trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
              onTap: () => open(q.id),
            ),
          ),
      ]),
    );
  }
}

/// Teklip: belgi, seneler, jemi baha, bahanyň düzümi (her biriniň öz pul birligi bolup biler), şertler.
class QuoteEditorScreen extends StatefulWidget {
  const QuoteEditorScreen({super.key, required this.lineId, required this.supplierId, this.quoteId});
  final String lineId;
  final String supplierId;
  final String? quoteId;

  @override
  State<QuoteEditorScreen> createState() => _QuoteEditorScreenState();
}

class _QuoteEditorScreenState extends State<QuoteEditorScreen> {
  late final Quotation? q0 = context.read<AppController>().procurement.quoteById(widget.quoteId ?? '');
  late final _number = TextEditingController(text: q0?.number);
  late final _currency = TextEditingController(text: _mainCurrency());
  late final _total = TextEditingController(text: q0?.total == null ? '' : formatAmount(q0!.total!.amount));
  late final _payment = TextEditingController(text: q0?.payment);
  late final _delivery = TextEditingController(text: q0?.delivery);
  late final _warranty = TextEditingController(text: q0?.warranty);
  late final _notes = TextEditingController(text: q0?.notes);
  late final _items = {
    for (final k in QuoteItemKind.values)
      k: TextEditingController(text: q0?.items[k] == null ? '' : formatAmount(q0!.items[k]!.amount)),
  };
  // boş: esasy pul birligi
  late final _itemCur = {
    for (final k in QuoteItemKind.values)
      k: TextEditingController(
          text: q0?.items[k] == null || q0!.items[k]!.currency == _currency.text ? '' : q0!.items[k]!.currency),
  };
  late DateTime? date = q0?.date;
  late DateTime? validUntil = q0?.validUntil;
  late List<String> docs = [...?q0?.documentIds];
  final bad = <String>{};

  /// Esasy pul birligi: jemi bahanyňky, ýogsa düzümiňki, ýogsa liniýanyňky.
  String _mainCurrency() {
    final q = q0;
    if (q?.total != null) return q!.total!.currency;
    if (q != null && q.items.isNotEmpty) return q.items.values.first.currency;
    return context.read<AppController>().procurement.lineById(widget.lineId)?.currency ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      _number,
      _currency,
      _total,
      _payment,
      _delivery,
      _warranty,
      _notes,
      ..._items.values,
      ..._itemCur.values
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _main => _currency.text.trim().toUpperCase();

  /// Doldurylan düzüm setirleri; san çözülmese NaN.
  Map<QuoteItemKind, Money> _parsedItems() => {
        for (final k in QuoteItemKind.values)
          if (parseAmount(_items[k]!.text) case final v?)
            k: Money(v, _itemCur[k]!.text.trim().isEmpty ? _main : _itemCur[k]!.text.trim().toUpperCase()),
      };

  Future<void> _pickDate(bool valid) async {
    final now = DateTime.now();
    final cur = valid ? validUntil : date;
    final d = await showDatePicker(
      context: context,
      initialDate: cur ?? now,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
    );
    if (d != null) setState(() => valid ? validUntil = d : date = d);
  }

  Future<void> _addDocs() async {
    final added = await context.read<AppController>().library.importDocs();
    if (added.isNotEmpty) setState(() => docs = [...docs, for (final d in added) d.id]);
  }

  Future<void> _save() async {
    final total = parseAmount(_total.text);
    final items = _parsedItems();
    setState(() {
      bad
        ..clear()
        ..addAll([
          if (total != null && total.isNaN) 'total',
          for (final e in items.entries)
            if (e.value.amount.isNaN) e.key.name,
        ]);
    });
    if (bad.isNotEmpty) return;
    await context.read<AppController>().procurement.saveQuote(QuoteDraft(
          id: q0?.id,
          lineId: widget.lineId,
          supplierId: widget.supplierId,
          number: _number.text,
          date: date,
          validUntil: validUntil,
          total: total == null ? null : Money(total, _main),
          items: items,
          payment: _payment.text,
          delivery: _delivery.text,
          warranty: _warranty.text,
          notes: _notes.text,
          documentIds: docs,
        ));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context)!;
    final proc = context.read<AppController>().procurement;
    if (!await confirmQaDelete(context, l.qtDeleteConfirm)) return;
    if (await proc.deleteQuote(q0!.id)) {
      if (mounted) Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l.qtInDecision)));
    }
  }

  Widget _date(String key, String label, DateTime? d, bool valid, bool locked) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: InkWell(
          key: ValueKey(key),
          onTap: locked ? null : () => _pickDate(valid),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: d == null || locked
                  ? const Icon(LucideIcons.calendar, size: 18)
                  : IconButton(
                      key: ValueKey('$key-clear'),
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () => setState(() => valid ? validUntil = null : date = null),
                    ),
            ),
            child: Text(d == null ? '' : formatDate(d)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final app = context.watch<AppController>();
    final proc = app.procurement;
    final line = proc.lineById(widget.lineId);
    final locked = line == null || proc.isProjectLocked(line.projectId);
    final text = Theme.of(context).textTheme;
    final items = _parsedItems().values.where((m) => !m.amount.isNaN).toList();
    final currencies = {for (final m in items) m.currency};
    void changed(String _) => setState(() {});

    Widget field(String key, TextEditingController c, String label, {int maxLines = 1, bool number = false}) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TextField(
            key: ValueKey(key),
            controller: c,
            readOnly: locked,
            minLines: 1,
            maxLines: maxLines,
            keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
            onChanged: changed,
            decoration: InputDecoration(labelText: label),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(q0 == null ? l.qtNew : l.qtEdit),
        actions: [
          if (q0 case final q?)
            IconButton(
              key: const ValueKey('qt-word'),
              tooltip: l.rpWordQuote,
              icon: const Icon(LucideIcons.fileText),
              onPressed: () => runReport(
                  context,
                  () => context.read<AppController>().makeQuoteWord(q.id, reportText(l),
                      fileName: [
                        l.cmpCommercial,
                        proc.supplierById(widget.supplierId)?.details.name ?? '',
                        if (q.number.isNotEmpty) q.number
                      ].join(' - '))),
            ),
          if (q0 != null && !locked)
            IconButton(
              key: const ValueKey('qt-delete'),
              tooltip: l.delete,
              icon: const Icon(LucideIcons.trash2, color: Color(0xFFDC2626)),
              onPressed: _delete,
            ),
        ],
      ),
      // ähli meýdançalar bir wagtda gurulýar (uzyn sanaw däl)
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          field('qt-no', _number, l.qtNumber),
          Row(spacing: 12, children: [
            Expanded(child: _date('qt-date', l.qtDate, date, false, locked)),
            Expanded(child: _date('qt-valid', l.qtValid, validUntil, true, locked)),
          ]),
          Row(spacing: 12, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  key: const ValueKey('qt-total'),
                  controller: _total,
                  readOnly: locked,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: changed,
                  decoration:
                      InputDecoration(labelText: l.qtTotal, errorText: bad.contains('total') ? l.qtTotal : null),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  key: const ValueKey('qt-currency'),
                  controller: _currency,
                  readOnly: locked,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: changed,
                  decoration: InputDecoration(labelText: l.qtCurrency),
                ),
              ),
            ),
          ]),
          if (currencies.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(l.qtMixedCurrency, style: text.bodySmall?.copyWith(color: const Color(0xFFF59E0B))),
            )
          else if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  l.qtSumOfItems(formatMoney(Money(items.fold(0.0, (s, m) => s + m.amount), currencies.single))),
                  style: text.bodySmall?.copyWith(color: kGrey)),
            ),
          const SizedBox(height: 16),
          Text(l.qtItems, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          for (final k in QuoteItemKind.values)
            Row(spacing: 12, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextField(
                    key: ValueKey('qt-item-${k.name}'),
                    controller: _items[k],
                    readOnly: locked,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: changed,
                    decoration: InputDecoration(
                        labelText: quoteItemLabel(l, k), errorText: bad.contains(k.name) ? quoteItemLabel(l, k) : null),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextField(
                    key: ValueKey('qt-item-cur-${k.name}'),
                    controller: _itemCur[k],
                    readOnly: locked,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: changed,
                    decoration: InputDecoration(labelText: l.qtCurrency, hintText: _main),
                  ),
                ),
              ),
            ]),
          const SizedBox(height: 8),
          field('qt-payment', _payment, l.qtPayment, maxLines: 3),
          field('qt-delivery', _delivery, l.qtDelivery, maxLines: 3),
          field('qt-warranty', _warranty, l.qtWarranty, maxLines: 3),
          field('qt-notes', _notes, l.qtNotes, maxLines: 6),
          if (q0 != null) ProcMediaCard(ownerId: q0!.id, keyPrefix: 'quote-media'),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text(l.qtDocs, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600))),
            if (!locked)
              TextButton.icon(
                key: const ValueKey('qt-doc-add'),
                onPressed: _addDocs,
                icon: const Icon(LucideIcons.paperclip, size: 18),
                label: Text(l.qtDocAdd),
              ),
          ]),
          for (final id in docs)
            if (app.library.byId(id) case final d?)
              DocTile(
                doc: d,
                subtitle: '${formatSize(d.size)} · ${formatDate(d.createdAt)}',
                trailing: locked
                    ? null
                    : IconButton(
                        key: ValueKey('qt-doc-del-$id'),
                        icon: const Icon(LucideIcons.x, color: kGrey, size: 18),
                        onPressed: () => setState(() => docs = [...docs]..remove(id)),
                      ),
              ),
          if (!locked) ...[
            const SizedBox(height: 20),
            FilledButton(
              key: const ValueKey('qt-save'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _save,
              child: Text(l.save),
            ),
          ],
        ]),
      ),
    );
  }
}
