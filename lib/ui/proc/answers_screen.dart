import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../files/attachment_tile.dart';
import '../files/file_format.dart';
import '../files/media_widgets.dart';
import '../qa/answer_input.dart';
import '../labels.dart';
import '../theme.dart';
import 'reports_ui.dart';

/// Üpjünçiniň jogaplaryny elde girizmek (meselem, telefon ýa-da duşuşykdan soň).
/// Jogaplar wersiýa boýunça saklanýar; ýapyk taslamada diňe okamak üçin.
class AnswersScreen extends StatefulWidget {
  const AnswersScreen({super.key, required this.lineId, required this.supplierId});
  final String lineId;
  final String supplierId;

  @override
  State<AnswersScreen> createState() => _AnswersScreenState();
}

class _AnswersScreenState extends State<AnswersScreen> {
  int? picked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = proc.lineById(widget.lineId);
    final supplier = proc.supplierById(widget.supplierId);
    if (line == null || supplier == null) return const Scaffold();
    final answered = proc.answerVersions(line.id, supplier.id);
    final issued = [for (final i in proc.issues(line.id, supplier.id)) i.versionNo];
    final current = proc.currentVersion(line.id)?.no;
    final nos = {...answered, ...issued, if (current != null) current}.toList()..sort();
    // jogap bar bolsa şol wersiýa, ýogsa iberilen, ýogsa häzirki
    final no = picked ?? answered.lastOrNull ?? issued.lastOrNull ?? current;
    final v = no == null ? null : proc.versionByNo(line.id, no);
    final locked = proc.isProjectLocked(line.projectId);
    final extras = proc.extras(line.id, supplier.id);
    final answers = v == null ? const <String, QuestionAnswer>{} : proc.answers(line.id, supplier.id, v.no);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.fmAnswers), actions: [
        if (v != null)
          IconButton(
            key: const ValueKey('ma-word'),
            tooltip: l.rpWordAnswers,
            icon: const Icon(LucideIcons.fileText),
            onPressed: () => runReport(
                context,
                () => context.read<AppController>().makeAnswersWord(line.id, supplier.id, reportText(l),
                    versionNo: v.no,
                    fileName: '${l.rpAnswersTitle} - ${supplier.details.name} - ${line.name} - v${v.no}')),
          ),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Text(supplier.details.name, style: text.titleMedium),
        if (locked)
          Card(
            margin: const EdgeInsets.only(top: 8),
            color: const Color(0xFFFFF7ED),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(spacing: 10, children: [
                const Icon(LucideIcons.lock, color: Color(0xFFF59E0B), size: 20),
                Expanded(child: Text(l.procLocked)),
              ]),
            ),
          ),
        if (nos.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 8, children: [
              for (final n in nos)
                ChoiceChip(
                  key: ValueKey('ma-v$n'),
                  label: Text(l.formVersionN(n)),
                  selected: n == no,
                  onSelected: (_) => setState(() => picked = n),
                ),
            ]),
          ),
        if (v == null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.formNoVersion, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          )
        else ...[
          for (final q in v.questions)
            _AnswerCard(
                key: ValueKey('ma-card-${v.no}-${q.id}'),
                lineId: line.id,
                supplierId: supplier.id,
                versionNo: v.no,
                q: q,
                answer: answers[q.id],
                locked: locked),
          for (final q in extras)
            _AnswerCard(
                key: ValueKey('ma-card-${v.no}-${q.id}'),
                lineId: line.id,
                supplierId: supplier.id,
                versionNo: v.no,
                q: q,
                answer: answers[q.id],
                locked: locked,
                extra: true),
        ],
      ]),
    );
  }
}

class _AnswerCard extends StatefulWidget {
  const _AnswerCard({
    super.key,
    required this.lineId,
    required this.supplierId,
    required this.versionNo,
    required this.q,
    required this.answer,
    required this.locked,
    this.extra = false,
  });
  final String lineId;
  final String supplierId;
  final int versionNo;
  final FormQuestion q;
  final QuestionAnswer? answer;
  final bool locked;
  final bool extra;

  @override
  State<_AnswerCard> createState() => _AnswerCardState();
}

class _AnswerCardState extends State<_AnswerCard> {
  late final _note = TextEditingController(text: widget.answer?.note ?? '');
  final _debNote = Debounce();

  @override
  void dispose() {
    _debNote.flush();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.read<AppController>().procurement;
    final w = widget;
    final q = w.q;
    final a = w.answer ?? const QuestionAnswer();
    final k = 'ma-${q.id}';
    final text = Theme.of(context).textTheme;
    final done = a.status != AnswerStatus.unanswered;
    final input = AnswerValueInput(
      keyPrefix: k,
      type: q.type,
      options: q.options,
      value: a.value,
      fixedUnit: q.type == AnswerType.number ? q.unit : null,
      onChanged: (v) => proc.setAnswerValue(w.lineId, w.supplierId, w.versionNo, q.id, v),
    );
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(done ? LucideIcons.circleCheck : LucideIcons.circle,
                size: 20, color: done ? const Color(0xFF10B981) : kBorder),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: q.title),
                    if (q.required) const TextSpan(text: ' *', style: TextStyle(color: Color(0xFFDC2626))),
                  ]),
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            ),
            if (w.extra) Text(l.fmExtra, style: text.labelSmall?.copyWith(color: kBlue)),
          ]),
          if (q.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 30, top: 2),
              child: Text(q.description, style: text.bodySmall?.copyWith(color: kGrey)),
            ),
          const SizedBox(height: 10),
          // ýapyk taslamada jogap görünýär, üýtgedilmeýär
          w.locked ? IgnorePointer(child: Opacity(opacity: 0.6, child: input)) : input,
          if (q.type != AnswerType.yesNo && !w.locked)
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                key: ValueKey('$k-na'),
                label: Text(l.answerNa),
                selected: a.notApplicable,
                onSelected: (on) => proc.setAnswerNa(w.lineId, w.supplierId, w.versionNo, q.id, on),
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            key: ValueKey('$k-note'),
            controller: _note,
            readOnly: w.locked,
            minLines: 1,
            maxLines: 5,
            decoration: InputDecoration(labelText: l.answerNote),
            onChanged: (s) => _debNote(() => proc.setAnswerNote(w.lineId, w.supplierId, w.versionNo, q.id, s)),
          ),
          if (!w.locked)
            MediaAddButtons(
              keyPrefix: k,
              onPicked: (atts) => proc.addAnswerAttachments(w.lineId, w.supplierId, w.versionNo, q.id, atts),
              extra: [
                IconButton(
                  key: ValueKey('$k-doc'),
                  tooltip: l.attachDoc,
                  icon: const Icon(LucideIcons.paperclip, size: 18, color: kBlue),
                  onPressed: () async {
                    final docs = await context.read<AppController>().library.importDocs();
                    await proc.addAnswerAttachments(w.lineId, w.supplierId, w.versionNo, q.id, [
                      for (final d in docs)
                        AnswerAttachment(
                            id: d.id, kind: AttachmentKind.document, documentId: d.id, createdAt: DateTime.now()),
                    ]);
                  },
                ),
              ],
            ),
          MediaStrip(
            items: a.attachments,
            onCaption: w.locked
                ? null
                : (id, s) => proc.setAnswerAttachmentCaption(w.lineId, w.supplierId, w.versionNo, q.id, id, s),
            onRemove:
                w.locked ? null : (id) => proc.removeAnswerAttachment(w.lineId, w.supplierId, w.versionNo, q.id, id),
          ),
          for (final x in a.attachments)
            if (x.kind == AttachmentKind.document)
              if (context.watch<AppController>().library.byId(x.documentId ?? '') case final d?)
                DocTile(
                  doc: d,
                  subtitle: formatSize(d.size),
                  trailing: w.locked
                      ? null
                      : IconButton(
                          key: ValueKey('$k-unlink-${x.id}'),
                          tooltip: l.removeAttachment,
                          icon: const Icon(LucideIcons.unlink, color: kGrey, size: 20),
                          onPressed: () => proc.removeAnswerAttachment(w.lineId, w.supplierId, w.versionNo, q.id, x.id),
                        ),
                ),
        ]),
      ),
    );
  }
}
