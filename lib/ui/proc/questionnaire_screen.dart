import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../../models/qa.dart';
import '../../services/export_service.dart';
import '../files/document_viewer.dart';
import 'answer_review_screen.dart';
import 'answers_screen.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../qa/question_editor_screen.dart';
import '../theme.dart';

/// Liniýanyň soragnamasy: Soraglar kitaphanasyndan saýlanan soraglar, wersiýalar; her üpjünçi üçin Word we goşmaça soraglar.
/// Tassyklanan wersiýa üýtgemeýär; üýtgeşmeler täze wersiýanyň garalamasyna ýazylýar.
class QuestionnaireScreen extends StatelessWidget {
  const QuestionnaireScreen({super.key, required this.lineId});
  final String lineId;

  Future<void> _publish(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final proc = context.read<AppController>().procurement;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l.formPublishConfirm(proc.versions(lineId).length + 1)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          FilledButton(
            key: const ValueKey('qf-publish-ok'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.formPublish),
          ),
        ],
      ),
    );
    if (ok == true) await proc.publishForm(lineId);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = proc.lineById(lineId);
    if (line == null) return Scaffold(appBar: AppBar());
    final editable = proc.formEditable(lineId);
    final current = proc.currentVersion(lineId);
    final draft = proc.formDraft(lineId);
    final shown = draft ?? current?.questions ?? const <FormQuestion>[];
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.formTitle),
        actions: [
          if (draft != null && current != null && editable)
            IconButton(
              key: const ValueKey('qf-discard'),
              tooltip: l.formDiscard,
              icon: const Icon(LucideIcons.undo2),
              onPressed: () => proc.discardDraft(lineId),
            ),
          IconButton(
            key: const ValueKey('qf-versions'),
            tooltip: l.formVersions,
            icon: const Icon(LucideIcons.history),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _VersionsScreen(lineId: lineId))),
          ),
        ],
      ),
      bottomNavigationBar: draft != null && draft.isNotEmpty && editable
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  key: const ValueKey('qf-publish'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () => _publish(context),
                  icon: const Icon(LucideIcons.badgeCheck),
                  label: Text(l.formPublish),
                ),
              ),
            )
          : null,
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Text(line.name, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(current == null ? l.formNoVersion : l.formCurrent(current.no, formatDate(current.publishedAt)),
            style: text.bodyMedium?.copyWith(color: kGrey)),
        if (!editable) _Note(icon: LucideIcons.lock, text: l.formLocked),
        if (draft != null && editable)
          _Note(
            icon: LucideIcons.pencilLine,
            text: [
              l.formDraftBanner(proc.versions(lineId).length + 1),
              if (current != null) l.formEditHint,
            ].join('\n'),
          ),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l.formEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ),
        if (editable)
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) {
              final ids = [for (final q in shown) q.sourceId];
              ids.insert(to, ids.removeAt(from));
              proc.reorderForm(lineId, ids);
            },
            children: [
              for (final (i, q) in shown.indexed)
                _QuestionTile(
                  key: ValueKey('fq-${q.sourceId}'),
                  index: i,
                  q: q,
                  onRequired: () => proc.setFormRequired(lineId, q.sourceId, !q.required),
                  onRemove: () => proc.removeFromForm(lineId, q.sourceId),
                ),
            ],
          )
        else
          for (final (i, q) in shown.indexed) _QuestionTile(key: ValueKey('fq-${q.sourceId}'), index: i, q: q),
        if (editable) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('qf-add'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () async {
              final ids = await pickQuestions(context, exclude: {for (final q in shown) q.sourceId});
              if (ids.isNotEmpty) await proc.addToForm(lineId, ids);
            },
            icon: const Icon(LucideIcons.plus),
            label: Text(l.qaAdd),
          ),
        ],
        const SizedBox(height: 24),
        Text(l.suppliers, style: text.titleMedium),
        if (proc.candidates(lineId).isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(l.supLineEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ),
        for (final s in proc.candidates(lineId)) _SupplierCard(lineId: lineId, supplier: s, editable: editable),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFFFFF7ED),
        margin: const EdgeInsets.only(top: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            Icon(icon, color: const Color(0xFFF59E0B), size: 20),
            Expanded(child: Text(text)),
          ]),
        ),
      );
}

/// Soragnamadaky sorag: belgi, ady, topar we ölçeg birligi; hökmany we aýyrmak (üýtgedip bolýan bolsa).
class _QuestionTile extends StatelessWidget {
  const _QuestionTile({super.key, required this.index, required this.q, this.onRequired, this.onRemove});
  final int index;
  final FormQuestion q;
  final VoidCallback? onRequired;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final sub = [q.groupName, q.unit].where((x) => x.isNotEmpty).join(' · ');
    final editable = onRemove != null;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 8, right: 4),
        leading: editable
            ? ReorderableDragStartListener(
                index: index,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(LucideIcons.gripVertical, color: kGrey, size: 18),
                  Text('${index + 1}'),
                ]),
              )
            : Text('${index + 1}'),
        title: Text(q.title),
        subtitle: Row(spacing: 4, children: [
          Icon(answerTypeIcon(q.type), size: 14, color: kGrey),
          Expanded(child: Text(sub.isEmpty ? answerTypeLabel(l, q.type) : sub)),
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (editable)
            IconButton(
              key: ValueKey('fq-req-${q.sourceId}'),
              tooltip: l.qaRequired,
              icon: Icon(LucideIcons.asterisk, color: q.required ? const Color(0xFFDC2626) : kBorder),
              onPressed: onRequired,
            )
          else if (q.required)
            const Icon(LucideIcons.asterisk, color: Color(0xFFDC2626), size: 18),
          if (editable)
            IconButton(
              key: ValueKey('fq-del-${q.sourceId}'),
              icon: const Icon(LucideIcons.x, color: kGrey),
              onPressed: onRemove,
            ),
        ]),
      ),
    );
  }
}

/// Bir üpjünçi: Word soragnamasy (soňky iberilen wersiýa) we goşmaça soraglary.
class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.lineId, required this.supplier, required this.editable});
  final String lineId;
  final Supplier supplier;
  final bool editable;

  /// Garalama bar bolsa haýsy wersiýa bilen taýýarlanjakdygy soralýar.
  Future<void> _makeWord(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final app = context.read<AppController>();
    final proc = app.procurement;
    final draft = proc.formDraft(lineId);
    final current = proc.currentVersion(lineId);
    if (draft != null && draft.isNotEmpty && proc.formEditable(lineId)) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l.formWordDraftQ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
            if (current != null)
              TextButton(
                key: const ValueKey('fw-use-current'),
                onPressed: () => Navigator.pop(ctx, 'current'),
                child: Text(l.formWordUseCurrent(current.no)),
              ),
            FilledButton(
              key: const ValueKey('fw-publish'),
              onPressed: () => Navigator.pop(ctx, 'publish'),
              child: Text(l.formWordPublishAndMake),
            ),
          ],
        ),
      );
      if (choice == null) return;
      if (choice == 'publish') await proc.publishForm(lineId);
    }
    final v = proc.currentVersion(lineId);
    if (v == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.formWordNoVersion)));
      }
      return;
    }
    final line = proc.lineById(lineId)!;
    final r = await app.makeQuestionnaireWord(lineId, supplier.id, wordLabels(l),
        fileName: '${l.formTitle} - ${supplier.details.name} - ${line.name} - v${v.no}');
    if (r == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l.formWordReady(r.doc.originalFileName)),
        actions: [
          TextButton(
            key: const ValueKey('fw-open'),
            onPressed: () {
              Navigator.pop(ctx);
              openDocument(context, r.doc);
            },
            child: Text(l.formWordOpen),
          ),
          TextButton(
            key: const ValueKey('fw-save'),
            onPressed: () async {
              final ok = await app.saveFileAs(r.doc.originalFileName, r.bytes, docxMime);
              if (ctx.mounted) Navigator.pop(ctx);
              if (ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.formWordSaved)));
              }
            },
            child: Text(l.formWordSave),
          ),
          FilledButton(key: const ValueKey('fw-close'), onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
        ],
      ),
    );
  }

  /// Doldurylan Word: okamak, barlag ekrany; ýalňyşlykda düşündiriş.
  Future<void> _importAnswers(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final app = context.read<AppController>();
    final imp = await app.pickAnswerDocx(lineId, supplier.id, placeholders: wordPlaceholders());
    if (imp == null || !context.mounted) return;
    if (imp.problem != null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(importProblemText(l, imp)),
          actions: [
            TextButton(key: const ValueKey('imp-ok'), onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
          ],
        ),
      );
      return;
    }
    final n = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => AnswerReviewScreen(imp: imp)));
    if (n != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.impSaved(n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final list = proc.extras(lineId, supplier.id);
    final issue = proc.lastIssue(lineId, supplier.id);
    final answeredIn = proc.answerVersions(lineId, supplier.id).lastOrNull;
    final answeredVersion = answeredIn == null ? null : proc.versionByNo(lineId, answeredIn);
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(supplier.details.name, style: text.titleSmall),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            FilledButton.tonalIcon(
              key: ValueKey('fw-${supplier.id}'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => _makeWord(context),
              icon: const Icon(LucideIcons.fileText, size: 18),
              label: Text(l.formWord),
            ),
            if (editable)
              OutlinedButton.icon(
                key: ValueKey('fr-${supplier.id}'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => _importAnswers(context),
                icon: const Icon(LucideIcons.fileInput, size: 18),
                label: Text(l.formImport),
              ),
            OutlinedButton.icon(
              key: ValueKey('fa-${supplier.id}'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => AnswersScreen(lineId: lineId, supplierId: supplier.id))),
              icon: const Icon(LucideIcons.squarePen, size: 18),
              label: Text(l.fmAnswers),
            ),
          ]),
          if (issue != null)
            Text(l.formWordIssued(issue.versionNo, formatDate(issue.createdAt)),
                style: text.bodySmall?.copyWith(color: kGrey)),
          if (answeredVersion != null)
            Builder(builder: (_) {
              // goşmaça soraglar hem sanalýar
              final ids = {
                for (final q in [...answeredVersion.questions, ...list]) q.id
              };
              final done = proc
                  .answers(lineId, supplier.id, answeredVersion.no)
                  .entries
                  .where((e) => ids.contains(e.key) && e.value.status != AnswerStatus.unanswered)
                  .length;
              return Text(l.formAnswered(answeredVersion.no, done, ids.length),
                  style: text.bodySmall?.copyWith(color: kGrey));
            }),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(child: Text(l.formExtras, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
            if (editable)
              TextButton.icon(
                key: ValueKey('fx-add-${supplier.id}'),
                onPressed: () async {
                  final ids = await pickQuestions(context, exclude: {for (final q in list) q.sourceId});
                  if (ids.isNotEmpty) await proc.addExtras(lineId, supplier.id, ids);
                },
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l.formExtraAdd),
              ),
          ]),
          if (list.isEmpty) Text(l.formExtrasHint, style: text.bodySmall?.copyWith(color: kGrey)),
          for (final q in list)
            Row(children: [
              const Icon(LucideIcons.messageCirclePlus, size: 16, color: kGrey),
              const SizedBox(width: 8),
              Expanded(child: Text(q.title)),
              // Word iberilen üpjünçiniň goşmaça soragy aýrylmaýar (jogaby gelip biler)
              if (editable && issue == null)
                IconButton(
                  key: ValueKey('fx-del-${supplier.id}-${q.id}'),
                  icon: const Icon(LucideIcons.x, color: kGrey, size: 18),
                  onPressed: () => proc.removeExtra(lineId, supplier.id, q.id),
                ),
            ]),
        ]),
      ),
    );
  }
}

/// Kitaphanadan soraglary saýlamak (topar boýunça ýa-da aýry); saýlanan id-leriň sanawy.
/// [exclude] eýýäm goşulan soraglar: görkezilýär, saýlanmaýar.
Future<List<String>> pickQuestions(BuildContext context, {required Set<String> exclude}) async {
  final ids = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _QuestionPicker(exclude: exclude),
  );
  return ids ?? const [];
}

class _QuestionPicker extends StatefulWidget {
  const _QuestionPicker({required this.exclude});
  final Set<String> exclude;

  @override
  State<_QuestionPicker> createState() => _QuestionPickerState();
}

class _QuestionPickerState extends State<_QuestionPicker> {
  final selected = <String>[];

  void _toggle(String id) => setState(() => selected.contains(id) ? selected.remove(id) : selected.add(id));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final questions = qa.libraryQuestions;
    final sections = <(String?, String)>[
      for (final g in qa.groups) (g.id, g.name),
      (null, l.qaNoGroup),
    ];
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
          child: Row(children: [
            Expanded(child: Text(l.formPickTitle, style: text.titleMedium)),
            TextButton.icon(
              key: const ValueKey('qp-new'),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const QuestionEditorScreen())),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l.qaNewQuestion),
            ),
          ]),
        ),
        Expanded(
          child: ListView(children: [
            if (questions.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l.formLibraryEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
              ),
            for (final (gid, name) in sections)
              ...() {
                final inGroup = [
                  for (final q in questions)
                    if (q.groupId == gid || (gid == null && qa.groupById(q.groupId ?? '') == null)) q,
                ];
                if (inGroup.isEmpty) return const <Widget>[];
                final free = [
                  for (final q in inGroup)
                    if (!widget.exclude.contains(q.id)) q.id
                ];
                final all = free.isNotEmpty && free.every(selected.contains);
                return <Widget>[
                  CheckboxListTile(
                    key: ValueKey('qp-group-${gid ?? 'none'}'),
                    value: all,
                    onChanged: free.isEmpty
                        ? null
                        : (_) => setState(() {
                              all
                                  ? selected.removeWhere(free.contains)
                                  : selected.addAll(free.where((id) => !selected.contains(id)));
                            }),
                    title: Text(name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  for (final q in inGroup)
                    CheckboxListTile(
                      key: ValueKey('qp-${q.id}'),
                      contentPadding: const EdgeInsets.only(left: 40, right: 16),
                      controlAffinity: ListTileControlAffinity.leading,
                      value: widget.exclude.contains(q.id) || selected.contains(q.id),
                      onChanged: widget.exclude.contains(q.id) ? null : (_) => _toggle(q.id),
                      title: Text(q.title),
                      subtitle:
                          widget.exclude.contains(q.id) ? Text(l.formInForm) : (q.unit.isEmpty ? null : Text(q.unit)),
                    ),
                ];
              }(),
          ]),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              key: const ValueKey('qp-done'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: selected.isEmpty ? null : () => Navigator.pop(context, [...selected]),
              child: Text(l.formPickAdd(selected.length)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Tassyklanan wersiýalar; birine basylsa onuň soraglary (diňe okamak üçin).
class _VersionsScreen extends StatelessWidget {
  const _VersionsScreen({required this.lineId});
  final String lineId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final versions = context.watch<AppController>().procurement.versions(lineId).reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.formVersions)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        if (versions.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.formNoVersion, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ),
        for (final v in versions)
          Card(
            key: ValueKey('fv-${v.no}'),
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              leading: const Icon(LucideIcons.fileCheck, color: kBlue),
              title: Text(l.formVersionN(v.no)),
              subtitle: Text('${formatDate(v.publishedAt)} · ${l.formQuestionsN(v.questions.length)}'),
              trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(l.formVersionN(v.no))),
                  body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                    for (final (i, q) in v.questions.indexed)
                      _QuestionTile(key: ValueKey('fq-${q.sourceId}'), index: i, q: q),
                  ]),
                ),
              )),
            ),
          ),
      ]),
    );
  }
}
