import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';
import 'archive_screen.dart';
import 'group_manager_screen.dart';
import 'qa_widgets.dart';
import 'qa_overview.dart';
import 'question_editor_screen.dart';
import 'question_import_screen.dart';

/// Soraglar sekmesi: soru kütüphanesi, bütün duşuşyklar (genel arama) ve garaşylýan işler.
class QaScreen extends StatelessWidget {
  const QaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.qaTab),
          actions: [
            IconButton(
              key: const ValueKey('qa-archive'),
              tooltip: l.qaArchive,
              icon: const Icon(LucideIcons.archive),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ArchiveScreen())),
            ),
            IconButton(
              key: const ValueKey('qa-manage-groups'),
              tooltip: l.qaManageGroups,
              icon: const Icon(LucideIcons.folders),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GroupManagerScreen())),
            ),
          ],
          bottom: TabBar(tabs: [
            Tab(key: const ValueKey('qa-tab-library'), text: l.qaTab),
            Tab(key: const ValueKey('qa-tab-visits'), text: l.lqVisits),
            Tab(key: const ValueKey('qa-tab-followups'), text: l.qaTabFollowUps),
          ]),
        ),
        body: const TabBarView(children: [_LibraryTab(), VisitsTab(), FollowUpsTab()]),
      ),
    );
  }
}

/// Kullanıcının soru kütüphanesi (arama, grup/etiket süzgeci, sıralama).
class _LibraryTab extends StatefulWidget {
  const _LibraryTab();

  @override
  State<_LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<_LibraryTab> {
  final _search = TextEditingController();
  String? groupId;
  String? tag;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _filtering => _search.text.trim().isNotEmpty || groupId != null || tag != null;

  bool _matches(QuestionTemplate q) {
    final term = _search.text.trim().toLowerCase();
    if (groupId != null && q.groupId != groupId) return false;
    if (tag != null && !q.tags.contains(tag)) return false;
    if (term.isEmpty) return true;
    return [q.title, q.description, ...q.tags].any((s) => s.toLowerCase().contains(term));
  }

  void _edit([String? id]) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => QuestionEditorScreen(templateId: id)));

  Widget _chip(Key key, String label, bool selected, VoidCallback onTap) => ChoiceChip(
        key: key,
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: kBlue,
        labelStyle: TextStyle(color: selected ? Colors.white : kText),
        onSelected: (_) => onTap(),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final qa = c.qa;
    final all = qa.libraryQuestions;
    final shown = all.where(_matches).toList();
    final tags = {for (final q in all) ...q.tags}.toList()..sort();
    final filtering = _filtering;

    final header = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TextField(
          key: const ValueKey('qa-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(LucideIcons.search, color: kGrey),
            hintText: l.qaSearchHint,
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(icon: const Icon(LucideIcons.x, color: kGrey), onPressed: () => setState(_search.clear)),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: FilledButton.icon(
          key: const ValueKey('qa-add'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _edit,
          icon: const Icon(LucideIcons.plus),
          label: Text(l.qaAdd),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: OutlinedButton.icon(
          key: const ValueKey('qa-import'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          onPressed: () => startQuestionImport(context),
          icon: const Icon(LucideIcons.fileInput),
          label: Text(l.qiImport),
        ),
      ),
      if (qa.groups.isNotEmpty || tags.isNotEmpty)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(spacing: 8, children: [
            for (final g in qa.groups)
              _chip(ValueKey('qa-group-${g.id}'), g.name, groupId == g.id,
                  () => setState(() => groupId = groupId == g.id ? null : g.id)),
            for (final t in tags)
              _chip(ValueKey('qa-tag-$t'), '#$t', tag == t, () => setState(() => tag = tag == t ? null : t)),
          ]),
        ),
      const SizedBox(height: 12),
      if (all.isEmpty)
        Padding(
          key: const ValueKey('qa-empty'),
          padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
          child: Column(children: [
            const Icon(LucideIcons.clipboardList, size: 48, color: kGrey),
            const SizedBox(height: 12),
            Text(l.qaEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ]),
        )
      else if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(l.notFound, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
        ),
    ]);

    return ReorderableListView.builder(
      key: const ValueKey('qa-list'),
      header: header,
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: shown.length,
      onReorderItem: (from, to) {
        final ids = [for (final q in shown) q.id];
        ids.insert(to, ids.removeAt(from));
        qa.reorderTemplates(ids);
      },
      itemBuilder: (_, i) => _QuestionRow(
        key: ValueKey('qa-row-${shown[i].id}'),
        q: shown[i],
        index: i,
        draggable: !filtering,
        onTap: () => _edit(shown[i].id),
      ),
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({super.key, required this.q, required this.index, required this.draggable, required this.onTap});

  final QuestionTemplate q;
  final int index;
  final bool draggable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.read<AppController>().qa;
    final group = q.groupId == null ? null : qa.groupById(q.groupId!);
    final used = qa.locationsUsing(q.id).length;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: kIconBg, borderRadius: BorderRadius.circular(10)),
              child: Icon(answerTypeIcon(q.type), size: 18, color: kBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  QaBadge(label: answerTypeLabel(l, q.type)),
                  if (group != null) QaBadge(label: group.name, color: kBlue, icon: LucideIcons.folder),
                  if (q.priority != QuestionPriority.none)
                    QaBadge(
                        key: ValueKey('qa-prio-${q.id}'),
                        label: priorityLabel(l, q.priority),
                        color: priorityColor(q.priority),
                        icon: LucideIcons.flag),
                  if (q.required)
                    QaBadge(
                        key: ValueKey('qa-required-${q.id}'),
                        label: l.qaRequired,
                        color: const Color(0xFFDC2626),
                        icon: LucideIcons.asterisk),
                  if (used > 0) QaBadge(label: l.qaUsedIn(used), icon: LucideIcons.mapPin),
                ]),
              ]),
            ),
            PopupMenuButton<String>(
              key: ValueKey('qa-menu-${q.id}'),
              icon: const Icon(LucideIcons.ellipsisVertical, color: kGrey, size: 20),
              onSelected: (v) async {
                switch (v) {
                  case 'edit':
                    onTap();
                  case 'duplicate':
                    await qa.duplicateTemplate(q.id);
                  case 'delete':
                    if (await confirmQaDelete(context, l.qaDeleteQuestionConfirm)) await qa.archiveTemplate(q.id);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(key: const ValueKey('qa-edit'), value: 'edit', child: Text(l.qaEdit)),
                PopupMenuItem(key: const ValueKey('qa-duplicate'), value: 'duplicate', child: Text(l.qaDuplicate)),
                PopupMenuItem(key: const ValueKey('qa-delete'), value: 'delete', child: Text(l.delete)),
              ],
            ),
            if (draggable)
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(LucideIcons.gripVertical, color: kGrey, size: 20),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
