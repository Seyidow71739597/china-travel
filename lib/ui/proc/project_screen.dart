import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../qa/qa_widgets.dart';
import '../files/media_widgets.dart';
import '../theme.dart';
import 'line_editor_screen.dart';
import 'currency_screen.dart';
import 'line_screen.dart';
import 'project_editor_screen.dart';
import 'reports_ui.dart';

/// Taslamanyň umumy maglumaty: belgi, ýagdaý, senler, düşündiriş; liniýalar; üýtgetmek, arhiw.
class ProjectScreen extends StatelessWidget {
  const ProjectScreen({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final p = proc.projectById(projectId);
    if (p == null) return Scaffold(appBar: AppBar());
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            key: const ValueKey('proj-edit'),
            tooltip: l.procEditProject,
            icon: const Icon(LucideIcons.pencil),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => ProjectEditorScreen(projectId: p.id))),
          ),
          if (!p.archived)
            PopupMenuButton<ProjectStatus>(
              key: const ValueKey('proj-status'),
              tooltip: l.procStatus,
              icon: const Icon(LucideIcons.ellipsisVertical),
              initialValue: p.status,
              onSelected: (s) => proc.setProjectStatus(p.id, s),
              itemBuilder: (_) => [
                for (final s in ProjectStatus.values)
                  if (s != ProjectStatus.archived)
                    PopupMenuItem(
                        key: ValueKey('proj-status-${s.name}'), value: s, child: Text(projectStatusLabel(l, s))),
              ],
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: text.titleMedium),
              const SizedBox(height: 6),
              // uzun durum adı (ör. Rusça) dar ekranda taşmasın: alt satıra iner
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                QaBadge(label: projectStatusLabel(l, p.status), color: projectStatusColor(p.status)),
                if (p.refNo.isNotEmpty) Text(p.refNo, style: text.bodyMedium?.copyWith(color: kGrey)),
              ]),
              const SizedBox(height: 8),
              Text(l.procCreated(formatDate(p.createdAt)), style: text.bodySmall?.copyWith(color: kGrey)),
              Text(p.deadline == null ? l.procNoDeadline : '${l.procDeadline}: ${formatDate(p.deadline!)}',
                  style: text.bodySmall?.copyWith(color: kGrey)),
              if (p.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(p.description, style: text.bodyMedium),
              ],
            ]),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(top: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const ValueKey('project-currency'),
            leading: const Icon(LucideIcons.coins, color: kBlue),
            title: Text(l.curTitle),
            subtitle: Text(p.compareCurrency.isEmpty ? l.curNone : l.curSummary(p.compareCurrency, p.rates.length)),
            trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
            onTap: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CurrencyScreen(projectId: p.id))),
          ),
        ),
        ReportsCard(projectId: p.id),
        const SizedBox(height: 16),
        _Lines(project: p),
        const SizedBox(height: 8),
        ProcMediaCard(ownerId: p.id, keyPrefix: 'project-media'),
        const SizedBox(height: 16),
        p.archived
            ? FilledButton.icon(
                key: const ValueKey('proj-reopen'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => proc.reopenProject(p.id),
                icon: const Icon(LucideIcons.archiveRestore),
                label: Text(l.visitReopen),
              )
            : OutlinedButton.icon(
                key: const ValueKey('proj-archive'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => proc.setProjectStatus(p.id, ProjectStatus.archived),
                icon: const Icon(LucideIcons.archive),
                label: Text(l.procArchive),
              ),
      ]),
    );
  }
}

/// Taslamanyň liniýalary; arhiwdäkiler aýratyn açylýar.
class _Lines extends StatefulWidget {
  const _Lines({required this.project});
  final ProcurementProject project;

  @override
  State<_Lines> createState() => _LinesState();
}

class _LinesState extends State<_Lines> {
  bool showArchived = false;

  void _push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final p = widget.project;
    final active = proc.lines(p.id);
    final archived = proc.archivedLines(p.id);
    final text = Theme.of(context).textTheme;

    Widget card(ProductionLine line) => Card(
          key: ValueKey('line-${line.id}'),
          margin: const EdgeInsets.only(top: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: kIconBg, borderRadius: BorderRadius.circular(kButtonRadius)),
              child: Icon(LucideIcons.cog, color: line.archived ? kGrey : kBlue),
            ),
            title: Text(line.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            subtitle: Text(l.supCount(line.supplierIds.length)),
            trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
            onTap: () => _push(LineScreen(lineId: line.id)),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(l.procLines, style: text.titleMedium)),
        if (!p.archived)
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            key: const ValueKey('proj-add-line'),
            onPressed: () => _push(LineEditorScreen(projectId: p.id)),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l.procAddLine),
          ),
      ]),
      if (active.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(l.procLinesEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
        ),
      for (final line in active) card(line),
      if (archived.isNotEmpty) ...[
        const SizedBox(height: 8),
        TextButton.icon(
          key: const ValueKey('proj-lines-archived'),
          onPressed: () => setState(() => showArchived = !showArchived),
          icon: Icon(showArchived ? LucideIcons.chevronUp : LucideIcons.chevronDown),
          label: Text(l.procArchivedLines(archived.length)),
        ),
        if (showArchived)
          for (final line in archived) card(line),
      ],
    ]);
  }
}
