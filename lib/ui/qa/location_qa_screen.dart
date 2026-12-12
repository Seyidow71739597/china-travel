import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';
import 'qa_widgets.dart';
import 'question_editor_screen.dart';
import 'visit_screen.dart';
import 'visit_row.dart';

/// Bir yerin soruları (kullanıcının seçtiği / yazdığı) ve o yere yapılan duşuşyklar.
class LocationQaScreen extends StatelessWidget {
  const LocationQaScreen({super.key, required this.placeId});
  final String placeId;

  void _openEditor(BuildContext context, {String? templateId}) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => QuestionEditorScreen(templateId: templateId, locationId: placeId)));

  Future<void> _newVisit(BuildContext context, String placeName, {required bool plan}) async {
    final r = await showDialog<(String, DateTime)>(context: context, builder: (_) => VisitDialog(plan: plan));
    if (r == null || !context.mounted) return;
    final v =
        await context.read<AppController>().qa.startVisit(placeId, placeName, title: r.$1, plannedAt: r.$2, start: !plan);
    // başlatılan duşuşyk hemen açılır; meýilleşdirilen listede kalır
    if (plan || !context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VisitScreen(visitId: v.id)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final qa = c.qa;
    final place = c.placeById(placeId);
    final questions = qa.questionsFor(placeId);
    final visits = qa.visitsFor(placeId);
    final text = Theme.of(context).textTheme;
    final placeName = place?.name ?? '';

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(title.toUpperCase(), style: text.labelMedium?.copyWith(color: kGrey)),
        );

    final header = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(children: [
          Expanded(
            child: FilledButton.icon(
              key: const ValueKey('lq-start'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => _newVisit(context, placeName, plan: false),
              icon: const Icon(LucideIcons.play),
              label: Text(l.lqStart),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              key: const ValueKey('lq-plan'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => _newVisit(context, placeName, plan: true),
              icon: const Icon(LucideIcons.calendarPlus),
              label: Text(l.lqPlan),
            ),
          ),
        ]),
      ),
      section(l.lqQuestions),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            key: const ValueKey('lq-pick'),
            onPressed: () => _pickQuestions(context, placeId),
            icon: const Icon(LucideIcons.listPlus),
            label: Text(l.lqPick),
          ),
          OutlinedButton.icon(
            key: const ValueKey('lq-new'),
            onPressed: () => _openEditor(context),
            icon: const Icon(LucideIcons.plus),
            label: Text(l.lqNewOnly),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      if (questions.isEmpty)
        Padding(
          key: const ValueKey('lq-empty'),
          padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
          child: Text(l.lqEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
        ),
    ]);

    final footer = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      section(l.lqVisits),
      if (visits.isEmpty)
        Padding(
          key: const ValueKey('lq-no-visits'),
          padding: const EdgeInsets.fromLTRB(32, 4, 32, 12),
          child: Text(l.lqNoVisits, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
        ),
      for (final v in visits) VisitRow(key: ValueKey('lq-visit-${v.id}'), visit: v),
      const SizedBox(height: 24),
    ]);

    return Scaffold(
      appBar: AppBar(title: Text(placeName)),
      body: ReorderableListView.builder(
        key: const ValueKey('lq-list'),
        header: header,
        footer: footer,
        buildDefaultDragHandles: false,
        itemCount: questions.length,
        onReorderItem: (from, to) {
          final ids = [for (final q in questions) q.id];
          ids.insert(to, ids.removeAt(from));
          qa.reorderLocation(placeId, ids);
        },
        itemBuilder: (_, i) {
          final q = questions[i];
          return _LocationQuestionRow(
            key: ValueKey('lq-row-${q.id}'),
            q: q,
            index: i,
            onEdit: () => _openEditor(context, templateId: q.id),
            onRemove: () => qa.unassign(placeId, q.id),
          );
        },
      ),
    );
  }
}

class _LocationQuestionRow extends StatelessWidget {
  const _LocationQuestionRow(
      {super.key, required this.q, required this.index, required this.onEdit, required this.onRemove});

  final QuestionTemplate q;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Row(children: [
          Icon(answerTypeIcon(q.type), size: 18, color: kBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, children: [
                QaBadge(label: answerTypeLabel(l, q.type)),
                if (!q.inLibrary)
                  QaBadge(
                      key: ValueKey('lq-only-${q.id}'), label: l.lqOnlyHere, color: kBlue, icon: LucideIcons.mapPin),
                if (q.priority != QuestionPriority.none)
                  QaBadge(
                      label: priorityLabel(l, q.priority), color: priorityColor(q.priority), icon: LucideIcons.flag),
                if (q.required)
                  QaBadge(label: l.qaRequired, color: const Color(0xFFDC2626), icon: LucideIcons.asterisk),
              ]),
            ]),
          ),
          PopupMenuButton<String>(
            key: ValueKey('lq-menu-${q.id}'),
            icon: const Icon(LucideIcons.ellipsisVertical, color: kGrey, size: 20),
            onSelected: (v) => v == 'edit' ? onEdit() : onRemove(),
            itemBuilder: (_) => [
              PopupMenuItem(
                  key: const ValueKey('lq-edit-only'),
                  value: 'edit',
                  child: Text(q.inLibrary ? l.lqEditOnly : l.qaEdit)),
              PopupMenuItem(key: const ValueKey('lq-remove'), value: 'remove', child: Text(l.lqRemove)),
            ],
          ),
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(LucideIcons.gripVertical, color: kGrey, size: 20),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Kütüphaneden bu yere henüz atanmamış soruları çoklu seçtirir (seçim sırasıyla eklenir).
Future<void> _pickQuestions(BuildContext context, String placeId) async {
  final l = AppLocalizations.of(context)!;
  final qa = context.read<AppController>().qa;
  final assigned = {for (final q in qa.questionsFor(placeId)) q.id};
  final choices = qa.libraryQuestions.where((q) => !assigned.contains(q.id)).toList();
  final picked = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final selected = <String>[];
      return StatefulBuilder(
        builder: (ctx, setState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(l.lqPick, style: Theme.of(ctx).textTheme.titleMedium),
              ),
              if (choices.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Text(l.lqPickEmpty, style: const TextStyle(color: kGrey)),
                ),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  for (final q in choices)
                    CheckboxListTile(
                      key: ValueKey('lq-pick-${q.id}'),
                      value: selected.contains(q.id),
                      title: Text(q.title),
                      subtitle: Text(answerTypeLabel(l, q.type)),
                      onChanged: (on) => setState(() => on == true ? selected.add(q.id) : selected.remove(q.id)),
                    ),
                ]),
              ),
              if (choices.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    key: const ValueKey('lq-pick-add'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: selected.isEmpty ? null : () => Navigator.pop(ctx, selected),
                    child: Text(l.lqPickAdd(selected.length)),
                  ),
                ),
            ]),
          ),
        ),
      );
    },
  );
  if (picked != null && picked.isNotEmpty) await qa.assign(placeId, picked);
}
