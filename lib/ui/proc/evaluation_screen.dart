import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../qa/qa_widgets.dart';
import '../theme.dart';

/// Liniýanyň agramly baha bermegi: kriteriýler (agram %, ugur, maglumat bilen baglanyşyk), ballar elde.
/// Eksik bal 0 sanalmaýar; netije diňe kömek, karary ulanyjy berýär.
class EvaluationScreen extends StatelessWidget {
  const EvaluationScreen({super.key, required this.lineId});
  final String lineId;

  static String fmtTotal(double v) => v.toStringAsFixed(1);

  void _snack(BuildContext context, String s) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(s)));

  Future<void> _note(BuildContext context, Criterion c, String supplierId, Score s) async {
    final proc = context.read<AppController>().procurement;
    final note = await showDialog<String>(context: context, builder: (_) => _NoteDialog(note: s.note));
    if (note != null) await proc.setScore(lineId, c.id, supplierId, s.value, note: note);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = proc.lineById(lineId);
    if (line == null) return const Scaffold();
    final e = proc.evaluation(lineId);
    final r = proc.evaluationResult(lineId);
    final editable = proc.formEditable(lineId);
    final suppliers = proc.candidates(lineId);
    final names = {for (final s in suppliers) s.id: s.details.name};
    final prices = proc.comparedPrices(lineId);
    final cmp = proc.comparison(lineId);
    final rows = {
      for (final x in [...cmp.common, ...cmp.partial]) x.q.id: x
    };
    final text = Theme.of(context).textTheme;
    const red = Color(0xFFDC2626), amber = Color(0xFFF59E0B);

    String valueText(Criterion c, String s) {
      if (c.linkPrice) return prices[s] == null ? '—' : formatMoney(prices[s]!);
      final row = rows[c.questionId];
      final v = row?.numbers[s];
      if (row == null || v == null || !row.numeric) return '—';
      final unit = (row.cells[s]?.answer?.value as NumberValue?)?.unit ?? '';
      return '${formatAmount(v)} $unit'.trim();
    }

    String linkText(Criterion c) => c.linkPrice
        ? l.evLinkPrice
        : c.questionId == null
            ? l.evLinkNone
            : rows[c.questionId]?.q.title ?? l.evLinkQuestion;

    return Scaffold(
      appBar: AppBar(title: Text(l.evTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        if (!editable)
          Card(
            color: const Color(0xFFFFF7ED),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(spacing: 10, children: [
                const Icon(LucideIcons.lock, color: amber, size: 20),
                Expanded(child: Text(line.archived ? l.lineArchivedNote : l.procLocked)),
              ]),
            ),
          ),
        // netije
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(spacing: 8, children: [
                Icon(r.complete ? LucideIcons.trophy : LucideIcons.triangleAlert,
                    color: r.complete ? kBlue : amber, size: 20),
                Expanded(child: Text(r.complete ? l.evResult : l.evIncomplete, style: text.titleMedium)),
              ]),
              const SizedBox(height: 8),
              for (final s in [
                ...r.ranking,
                for (final s in suppliers)
                  if (r.totals[s.id] == null) s.id
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(child: Text(names[s] ?? '')),
                    if (r.totals[s] != null)
                      Text(fmtTotal(r.totals[s]!), style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700))
                    else if ((r.missing[s] ?? 0) > 0)
                      Text(l.evMissingN(r.missing[s]!), style: text.bodySmall?.copyWith(color: amber))
                    else
                      Text('—', style: text.bodySmall?.copyWith(color: kGrey)),
                  ]),
                ),
              const SizedBox(height: 6),
              Text(l.evHint, style: text.bodySmall?.copyWith(color: kGrey)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(l.evScale, style: text.titleSmall),
          for (final n in [5, 10])
            ChoiceChip(
              key: ValueKey('ev-scale-$n'),
              label: Text('1–$n'),
              selected: e.scale == n,
              onSelected: !editable
                  ? null
                  : (_) async {
                      if (!await proc.setScale(lineId, n) && e.hasScores && context.mounted) {
                        _snack(context, l.evScaleLocked);
                      }
                    },
            ),
        ]),
        const SizedBox(height: 12),
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              Text(l.evCriteria, style: text.titleMedium),
              if (editable)
                FilledButton.tonalIcon(
                  key: const ValueKey('ev-add'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => _CriterionEditor(lineId: lineId))),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l.evAdd),
                ),
            ]),
        if (e.criteria.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(l.evNoCriteria, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          )
        else ...[
          Text(l.evWeightSum(formatAmount(r.weightSum)), style: text.bodyMedium),
          if (!r.weightsOk) Text(l.evWeightBad, style: text.bodySmall?.copyWith(color: red)),
        ],
        for (final c in e.criteria)
          Card(
            margin: const EdgeInsets.only(top: 10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                InkWell(
                  key: ValueKey('ev-crit-${c.id}'),
                  onTap: !editable
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => _CriterionEditor(lineId: lineId, criterion: c))),
                  child: Row(children: [
                    Expanded(
                      child: Text(c.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    Text('${formatAmount(c.weight)}%', style: text.titleSmall?.copyWith(color: kBlue)),
                    const SizedBox(width: 4),
                    Icon(c.direction == ScoreDirection.higher ? LucideIcons.trendingUp : LucideIcons.trendingDown,
                        size: 18, color: kGrey),
                    if (editable) const Icon(LucideIcons.chevronRight, size: 18, color: kGrey),
                  ]),
                ),
                Text('${linkText(c)} · ${c.direction == ScoreDirection.higher ? l.evDirHigher : l.evDirLower}',
                    style: text.bodySmall?.copyWith(color: kGrey)),
                if (editable && (c.linkPrice || c.questionId != null))
                  TextButton.icon(
                    key: ValueKey('ev-auto-${c.id}'),
                    onPressed: () async {
                      final n = await proc.applySuggestions(lineId, c.id);
                      if (context.mounted) _snack(context, n > 0 ? l.evSuggested(n) : l.evNothingToSuggest);
                    },
                    icon: const Icon(LucideIcons.wandSparkles, size: 18),
                    label: Text(l.evSuggest),
                  ),
                for (final s in suppliers)
                  Builder(builder: (_) {
                    final score = e.scores[c.id]?[s.id];
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(s.details.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              if (c.linkPrice || c.questionId != null)
                                Text(valueText(c, s.id), style: text.bodySmall?.copyWith(color: kGrey)),
                            ]),
                          ),
                          DropdownButton<int>(
                            key: ValueKey('ev-s-${c.id}-${s.id}'),
                            value: score?.value,
                            hint: const Text('—'),
                            underline: const SizedBox.shrink(),
                            items: [
                              const DropdownMenuItem(value: 0, child: Text('—')),
                              for (var i = 1; i <= e.scale; i++) DropdownMenuItem(value: i, child: Text('$i')),
                            ],
                            onChanged: !editable
                                ? null
                                : (v) => proc.setScore(lineId, c.id, s.id, v == 0 ? null : v, note: score?.note ?? ''),
                          ),
                          if (editable && score != null)
                            IconButton(
                              key: ValueKey('ev-n-${c.id}-${s.id}'),
                              tooltip: l.evScoreNote,
                              icon: Icon(LucideIcons.messageSquareText,
                                  size: 18, color: score.note.isEmpty ? kGrey : kBlue),
                              onPressed: () => _note(context, c, s.id, score),
                            ),
                        ]),
                        if (score != null && score.note.isNotEmpty)
                          Text(score.note, style: text.bodySmall?.copyWith(color: kGrey)),
                      ]),
                    );
                  }),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.note});
  final String note;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _ctl = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l.evScoreNote),
      content: TextField(key: const ValueKey('ev-note'), controller: _ctl, autofocus: true, minLines: 2, maxLines: 6),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
            key: const ValueKey('ev-note-save'),
            onPressed: () => Navigator.pop(context, _ctl.text),
            child: Text(l.save)),
      ],
    );
  }
}

/// Kriteriý: ady, agramy, ugry we maglumat bilen baglanyşygy (baha ýa-da san soragy).
class _CriterionEditor extends StatefulWidget {
  const _CriterionEditor({required this.lineId, this.criterion});
  final String lineId;
  final Criterion? criterion;

  @override
  State<_CriterionEditor> createState() => _CriterionEditorState();
}

enum _Link { none, price, question }

class _CriterionEditorState extends State<_CriterionEditor> {
  late final c0 = widget.criterion;
  late final _name = TextEditingController(text: c0?.name);
  late final _weight = TextEditingController(text: c0 == null ? '' : formatAmount(c0!.weight));
  late ScoreDirection dir = c0?.direction ?? ScoreDirection.higher;
  late _Link link = c0 == null || (!c0!.linkPrice && c0!.questionId == null)
      ? _Link.none
      : c0!.linkPrice
          ? _Link.price
          : _Link.question;
  late String? questionId = c0?.questionId;
  bool nameError = false, weightError = false;

  @override
  void dispose() {
    _name.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final proc = context.read<AppController>().procurement;
    final w = parseAmount(_weight.text) ?? 0;
    setState(() {
      nameError = _name.text.trim().isEmpty;
      weightError = w.isNaN || w < 0 || w > 100;
    });
    if (nameError || weightError) return;
    final qid = link == _Link.question ? questionId : null;
    final old = c0;
    if (old == null) {
      await proc.addCriterion(widget.lineId,
          name: _name.text, weight: w, direction: dir, linkPrice: link == _Link.price, questionId: qid);
    } else {
      await proc.updateCriterion(
          widget.lineId,
          old.copyWith(
              name: _name.text, weight: w, direction: dir, linkPrice: link == _Link.price, questionId: () => qid));
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context)!;
    final proc = context.read<AppController>().procurement;
    if (!await confirmQaDelete(context, l.evDeleteConfirm)) return;
    await proc.removeCriterion(widget.lineId, c0!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final cmp = proc.comparison(widget.lineId);
    final numberQs = [
      for (final r in [...cmp.common, ...cmp.partial])
        if (r.q.type == AnswerType.number) r.q,
    ];
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.evCriterion),
        actions: [
          if (c0 != null)
            IconButton(
              key: const ValueKey('ev-crit-delete'),
              tooltip: l.delete,
              icon: const Icon(LucideIcons.trash2, color: Color(0xFFDC2626)),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        TextField(
          key: const ValueKey('ev-name'),
          controller: _name,
          decoration: InputDecoration(labelText: l.evName, errorText: nameError ? l.evName : null),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('ev-weight'),
          controller: _weight,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l.evWeight, errorText: weightError ? l.evBadWeight : null),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (d, label, key) in [
            (ScoreDirection.higher, l.evDirHigher, 'ev-dir-higher'),
            (ScoreDirection.lower, l.evDirLower, 'ev-dir-lower'),
          ])
            ChoiceChip(
                key: ValueKey(key), label: Text(label), selected: dir == d, onSelected: (_) => setState(() => dir = d)),
        ]),
        const SizedBox(height: 16),
        Text(l.evLink, style: text.titleSmall),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (k, label, key) in [
            (_Link.none, l.evLinkNone, 'ev-link-none'),
            (_Link.price, l.evLinkPrice, 'ev-link-price'),
            (_Link.question, l.evLinkQuestion, 'ev-link-q'),
          ])
            ChoiceChip(
                key: ValueKey(key),
                label: Text(label),
                selected: link == k,
                onSelected: (_) => setState(() => link = k)),
        ]),
        if (link == _Link.question)
          numberQs.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l.evNoNumberQuestions, style: text.bodySmall?.copyWith(color: kGrey)),
                )
              : DropdownButton<String>(
                  key: const ValueKey('ev-q'),
                  isExpanded: true,
                  value: numberQs.any((q) => q.id == questionId) ? questionId : null,
                  hint: Text(l.evLinkQuestion),
                  items: [
                    for (final q in numberQs)
                      DropdownMenuItem(
                          value: q.id,
                          child: Text(q.unit.isEmpty ? q.title : '${q.title} (${q.unit})',
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => questionId = v),
                ),
        const SizedBox(height: 24),
        FilledButton(
          key: const ValueKey('ev-crit-save'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _save,
          child: Text(l.save),
        ),
      ]),
    );
  }
}
