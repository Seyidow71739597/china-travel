import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';
import 'evaluation_screen.dart';

/// Liniýanyň ýeňijisi: diňe bir üpjünçi, tassyklamadan öň jemleme; täzeden açmak sebäp bilen we taryhda.
class DecisionScreen extends StatefulWidget {
  const DecisionScreen({super.key, required this.lineId});
  final String lineId;

  @override
  State<DecisionScreen> createState() => _DecisionScreenState();
}

class _DecisionScreenState extends State<DecisionScreen> {
  String? picked;
  final _strengths = TextEditingController(), _weaknesses = TextEditingController(), _notes = TextEditingController();

  @override
  void dispose() {
    for (final c in [_strengths, _weaknesses, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String _name(String id) => context.read<AppController>().procurement.supplierById(id)?.details.name ?? '—';

  String _score(AppLocalizations l, double? v) =>
      v == null ? l.decScoreIncomplete : l.decScore(EvaluationScreen.fmtTotal(v));

  String _price(AppLocalizations l, Money? m) => l.decPrice(m == null ? '—' : formatMoney(m));

  Future<void> _review() async {
    final l = AppLocalizations.of(context)!;
    final proc = context.read<AppController>().procurement;
    final s = picked;
    if (s == null) return;
    final r = proc.evaluationResult(widget.lineId);
    final others = [
      for (final c in proc.candidates(widget.lineId))
        if (c.id != s) c.id
    ];
    final text = Theme.of(context).textTheme;
    Widget block(String title, String body) => body.trim().isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: text.labelLarge?.copyWith(color: kGrey)),
              Text(body.trim()),
            ]),
          );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.decConfirmTitle),
        content: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(spacing: 8, children: [
              const Icon(LucideIcons.trophy, color: kBlue, size: 20),
              Expanded(child: Text(_name(s), style: text.titleMedium)),
            ]),
            const SizedBox(height: 6),
            Text(_score(l, r.totals[s])),
            Text(_price(l, proc.latestQuote(widget.lineId, s)?.totalPrice)),
            if (!r.complete)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(l.decEvalWarn, style: text.bodySmall?.copyWith(color: const Color(0xFFF59E0B))),
              ),
            block(l.decStrengths, _strengths.text),
            block(l.decWeaknesses, _weaknesses.text),
            block(l.decNotes, _notes.text),
            if (others.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(l.decOthers, style: text.labelLarge?.copyWith(color: kGrey)),
              for (final o in others)
                Text(
                    '${_name(o)} — ${_score(l, r.totals[o])}, ${_price(l, proc.latestQuote(widget.lineId, o)?.totalPrice)}'),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(
              key: const ValueKey('dec-confirm'), onPressed: () => Navigator.pop(ctx, true), child: Text(l.decConfirm)),
        ],
      ),
    );
    if (ok != true) return;
    await proc.decide(widget.lineId, s, strengths: _strengths.text, weaknesses: _weaknesses.text, notes: _notes.text);
    setState(() => picked = null);
  }

  Future<void> _reopen() async {
    final proc = context.read<AppController>().procurement;
    final reason = await showDialog<String>(context: context, builder: (_) => const _ReopenDialog());
    if (reason == null) return;
    await proc.reopenDecision(widget.lineId, reason);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = proc.lineById(widget.lineId);
    if (line == null) return const Scaffold();
    final d = proc.decisionOf(line.id);
    final editable = proc.formEditable(line.id);
    final past = [
      for (final x in proc.decisionHistory(line.id))
        if (!x.active) x
    ];
    final text = Theme.of(context).textTheme;

    Widget section(String title, String body) => body.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: text.labelLarge?.copyWith(color: kGrey)),
              Text(body),
            ]),
          );

    List<Widget> current(LineDecision d) => [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(spacing: 10, children: [
                  const Icon(LucideIcons.trophy, color: kBlue),
                  Expanded(child: Text(l.decWinner(_name(d.supplierId)), style: text.titleMedium)),
                ]),
                const SizedBox(height: 8),
                Text(l.decDate(formatDate(d.decidedAt)), style: text.bodySmall?.copyWith(color: kGrey)),
                if (d.versionNo != null)
                  Text(l.formVersionN(d.versionNo!), style: text.bodySmall?.copyWith(color: kGrey)),
                const SizedBox(height: 6),
                Text(_score(l, d.score)),
                Text(_price(l, d.price)),
                section(l.decStrengths, d.strengths),
                section(l.decWeaknesses, d.weaknesses),
                section(l.decNotes, d.notes),
                if (d.totals.length > 1) ...[
                  const SizedBox(height: 10),
                  Text(l.decOthers, style: text.labelLarge?.copyWith(color: kGrey)),
                  for (final e in d.totals.entries)
                    if (e.key != d.supplierId) Text('${_name(e.key)} — ${_score(l, e.value)}'),
                ],
              ]),
            ),
          ),
          if (editable)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton.icon(
                key: const ValueKey('dec-reopen'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: _reopen,
                icon: const Icon(LucideIcons.rotateCcw),
                label: Text(l.decReopen),
              ),
            ),
        ];

    List<Widget> choose() {
      if (!editable) {
        return [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.decNone, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ),
        ];
      }
      final r = proc.evaluationResult(line.id);
      return [
        Text(l.decPickHint, style: text.bodyMedium),
        if (!r.complete)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(l.decEvalWarn, style: text.bodySmall?.copyWith(color: const Color(0xFFF59E0B))),
          ),
        const SizedBox(height: 8),
        for (final s in proc.candidates(line.id))
          Card(
            margin: const EdgeInsets.only(top: 8),
            clipBehavior: Clip.antiAlias,
            shape: picked == s.id
                ? RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kCardRadius), side: const BorderSide(color: kBlue, width: 2))
                : null,
            child: ListTile(
              key: ValueKey('dec-pick-${s.id}'),
              leading: Icon(picked == s.id ? LucideIcons.circleCheck : LucideIcons.circle,
                  color: picked == s.id ? kBlue : kBorder),
              title: Text(s.details.name),
              subtitle:
                  Text('${_score(l, r.totals[s.id])} · ${_price(l, proc.latestQuote(line.id, s.id)?.totalPrice)}'),
              onTap: () => setState(() => picked = s.id),
            ),
          ),
        const SizedBox(height: 12),
        for (final (key, c, label) in [
          ('dec-strengths', _strengths, l.decStrengths),
          ('dec-weaknesses', _weaknesses, l.decWeaknesses),
          ('dec-notes', _notes, l.decNotes),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
              key: ValueKey(key),
              controller: c,
              minLines: 1,
              maxLines: 5,
              decoration: InputDecoration(labelText: label),
            ),
          ),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const ValueKey('dec-review'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: picked == null ? null : _review,
          icon: const Icon(LucideIcons.trophy),
          label: Text(l.decReview),
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.decTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        ...d == null ? choose() : current(d),
        if (past.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(l.decHistory, style: text.titleMedium),
          for (final x in past)
            Card(
              margin: const EdgeInsets.only(top: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.decWinner(_name(x.supplierId)), style: text.titleSmall),
                  Text(l.decDate(formatDate(x.decidedAt)), style: text.bodySmall?.copyWith(color: kGrey)),
                  if (x.notes.isNotEmpty) Text(x.notes, style: text.bodySmall),
                  Text(l.decReopened(formatDate(x.reopenedAt!), x.reopenNote),
                      style: text.bodySmall?.copyWith(color: const Color(0xFFF59E0B))),
                ]),
              ),
            ),
        ],
      ]),
    );
  }
}

class _ReopenDialog extends StatefulWidget {
  const _ReopenDialog();

  @override
  State<_ReopenDialog> createState() => _ReopenDialogState();
}

class _ReopenDialogState extends State<_ReopenDialog> {
  final _ctl = TextEditingController();
  bool error = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l.decReopen),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.decReopenQ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('dec-reopen-reason'),
          controller: _ctl,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(labelText: l.decReopenReason, errorText: error ? l.decReopenReason : null),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const ValueKey('dec-reopen-confirm'),
          onPressed: () {
            if (_ctl.text.trim().isEmpty) {
              setState(() => error = true);
              return;
            }
            Navigator.pop(context, _ctl.text);
          },
          child: Text(l.decReopen),
        ),
      ],
    );
  }
}
