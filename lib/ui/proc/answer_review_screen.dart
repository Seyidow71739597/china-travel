import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../services/answer_import.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../qa/qa_widgets.dart';
import '../theme.dart';

/// Word-den okalan jogaplary barlamak. Ulanyjy tassyklaýança hiç zat saklanmaýar;
/// tapawutly jogapda öňki jogap saýlanýança goralýar. Ýatyrylsa göçürilen faýl pozulýar.
/// Saklananda saklanan jogap sany bilen ýapylýar.
class AnswerReviewScreen extends StatefulWidget {
  const AnswerReviewScreen({super.key, required this.imp});
  final AnswerImport imp;

  @override
  State<AnswerReviewScreen> createState() => _AnswerReviewScreenState();
}

class _AnswerReviewScreenState extends State<AnswerReviewScreen> {
  /// Tapawutly jogapda täzesi saýlananlar.
  final takeNew = <String>{};

  /// Düşnüksiz jogaby bellik hökmünde saklamak.
  final asNote = <String>{};
  bool saving = false;

  Map<String, QuestionAnswer> get _chosen => {
        for (final i in widget.imp.items)
          if (i.question case final q?)
            if (i.kind == ReviewKind.matched || (i.kind == ReviewKind.overwrite && takeNew.contains(q.id)))
              q.id: i.incoming!
            else if (i.kind == ReviewKind.ambiguous && asNote.contains(q.id))
              q.id: QuestionAnswer(note: i.raw),
      };

  Future<void> _save() async {
    setState(() => saving = true);
    final n = await context.read<AppController>().confirmAnswerImport(widget.imp, _chosen);
    if (mounted) Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final imp = widget.imp;
    final text = Theme.of(context).textTheme;
    final chosen = _chosen;
    const order = [
      ReviewKind.overwrite,
      ReviewKind.ambiguous,
      ReviewKind.matched,
      ReviewKind.unrecognized,
      ReviewKind.missing,
      ReviewKind.same,
    ];
    String title(ReviewKind k) => switch (k) {
          ReviewKind.matched => l.impMatched,
          ReviewKind.overwrite => l.impOverwrite,
          ReviewKind.same => l.impSame,
          ReviewKind.ambiguous => l.impAmbiguous,
          ReviewKind.missing => imp.file == null ? l.impMissingVisit : l.impMissing,
          ReviewKind.unrecognized => l.impUnrecognized,
        };
    Color color(ReviewKind k) => switch (k) {
          ReviewKind.matched => const Color(0xFF10B981),
          ReviewKind.overwrite => const Color(0xFFF59E0B),
          ReviewKind.ambiguous => const Color(0xFFDC2626),
          ReviewKind.unrecognized => const Color(0xFF7C3AED),
          ReviewKind.missing || ReviewKind.same => kGrey,
        };

    return PopScope<int>(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && result == null) context.read<AppController>().discardAnswerImport(imp);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.impTitle)),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              key: const ValueKey('rv-save'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: chosen.isEmpty || saving ? null : _save,
              icon: const Icon(LucideIcons.check),
              label: Text(l.impSave(chosen.length)),
            ),
          ),
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          Text(imp.file == null ? imp.sourceTitle : l.impFile(imp.file!.name), style: text.bodyMedium),
          Text(l.impVersion(imp.versionNo), style: text.bodySmall?.copyWith(color: kGrey)),
          if (imp.byRefs) _Warn(l.impByRefs) else if (imp.noProps) _Warn(l.impNoProps),
          for (final k in order)
            if (imp.items.where((i) => i.kind == k).toList() case final items when items.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(spacing: 8, children: [
                QaBadge(label: '${items.length}', color: color(k)),
                Expanded(child: Text(title(k), style: text.titleSmall)),
              ]),
              for (final i in items) _item(l, i, text),
            ],
        ]),
      ),
    );
  }

  Widget _item(AppLocalizations l, ReviewItem i, TextTheme text) {
    final q = i.question;
    final head = q == null
        ? Text(i.ref == null ? '—' : '[Q-${i.ref}]', style: text.bodySmall?.copyWith(color: kGrey))
        : Text(q.title, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600));
    Widget value(String label, String v) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('$label: $v', style: text.bodyMedium),
        );
    final children = <Widget>[head];
    switch (i.kind) {
      case ReviewKind.matched || ReviewKind.same:
        children.add(Text(formAnswerText(l, q!, i.incoming), style: text.bodyMedium));
        if (i.incoming?.note.isNotEmpty ?? false) {
          children.add(Text(i.incoming!.note, style: text.bodySmall?.copyWith(color: kGrey)));
        }
      case ReviewKind.overwrite:
        children.add(Wrap(spacing: 8, runSpacing: 4, children: [
          ChoiceChip(
            key: ValueKey('rv-old-${q!.id}'),
            label: Text('${l.impOld}: ${formAnswerText(l, q, i.existing)}'),
            selected: !takeNew.contains(q.id),
            onSelected: (_) => setState(() => takeNew.remove(q.id)),
          ),
          ChoiceChip(
            key: ValueKey('rv-new-${q.id}'),
            label: Text('${l.impNew}: ${formAnswerText(l, q, i.incoming)}'),
            selected: takeNew.contains(q.id),
            onSelected: (_) => setState(() => takeNew.add(q.id)),
          ),
        ]));
      case ReviewKind.ambiguous:
        children.add(value('«${i.raw}»', answerTypeLabel(l, q!.type)));
        children.add(SwitchListTile(
          key: ValueKey('rv-note-${q.id}'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l.impKeepAsNote),
          value: asNote.contains(q.id),
          onChanged: (v) => setState(() => v ? asNote.add(q.id) : asNote.remove(q.id)),
        ));
      case ReviewKind.missing:
        if (i.existing != null) children.add(value(l.impOld, formAnswerText(l, q!, i.existing)));
      case ReviewKind.unrecognized:
        children.add(Text(i.raw, style: text.bodyMedium));
    }
    return Card(
      key: q == null ? null : ValueKey('rv-${q.id}'),
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );
  }
}

class _Warn extends StatelessWidget {
  const _Warn(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFFFFF7ED),
        margin: const EdgeInsets.only(top: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            const Icon(LucideIcons.triangleAlert, color: Color(0xFFF59E0B), size: 20),
            Expanded(child: Text(text)),
          ]),
        ),
      );
}
