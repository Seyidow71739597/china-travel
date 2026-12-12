import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../qa/qa_widgets.dart';
import '../theme.dart';
import 'company_screen.dart';
import 'project_editor_screen.dart';
import 'project_screen.dart';
import 'suppliers_screen.dart';

/// Satyn alyş sekmesi: satın alma projeleri (işjeň / arhiw), üpjünçiler ve şirket profili.
class ProcScreen extends StatefulWidget {
  const ProcScreen({super.key});

  @override
  State<ProcScreen> createState() => _ProcScreenState();
}

class _ProcScreenState extends State<ProcScreen> {
  bool archived = false;

  void _push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final list = archived ? proc.archivedProjects : proc.activeProjects;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.procTab),
        actions: [
          IconButton(
            key: const ValueKey('proc-suppliers'),
            tooltip: l.suppliers,
            icon: const Icon(LucideIcons.users),
            onPressed: () => _push(const SuppliersScreen()),
          ),
          IconButton(
            key: const ValueKey('proc-company'),
            tooltip: l.procCompany,
            icon: const Icon(LucideIcons.building2),
            onPressed: () => _push(const CompanyScreen()),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
        FilledButton.icon(
          key: const ValueKey('proc-add'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _push(const ProjectEditorScreen()),
          icon: const Icon(LucideIcons.plus),
          label: Text(l.procAddProject),
        ),
        const SizedBox(height: 12),
        Row(spacing: 8, children: [
          ChoiceChip(
            key: const ValueKey('proc-filter-active'),
            label: Text(l.procActive),
            selected: !archived,
            onSelected: (_) => setState(() => archived = false),
          ),
          ChoiceChip(
            key: const ValueKey('proc-filter-archived'),
            label: Text(l.qaArchive),
            selected: archived,
            onSelected: (_) => setState(() => archived = true),
          ),
        ]),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Padding(
            key: const ValueKey('proc-empty'),
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            child: Column(children: [
              const Icon(LucideIcons.shoppingCart, size: 48, color: kGrey),
              const SizedBox(height: 12),
              Text(archived ? l.procArchivedEmpty : l.procEmpty,
                  textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
            ]),
          ),
        for (final p in list) _ProjectCard(project: p, onTap: () => _push(ProjectScreen(projectId: p.id))),
      ]),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});
  final ProcurementProject project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final p = project;
    final text = Theme.of(context).textTheme;
    return Card(
      key: ValueKey('proc-project-${p.id}'),
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: kIconBg, borderRadius: BorderRadius.circular(kButtonRadius)),
              child: const Icon(LucideIcons.factory, color: kBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  QaBadge(label: projectStatusLabel(l, p.status), color: projectStatusColor(p.status)),
                  if (p.refNo.isNotEmpty) Text(p.refNo, style: text.bodySmall?.copyWith(color: kGrey)),
                  if (p.deadline != null)
                    Text('${l.procDeadline}: ${formatDate(p.deadline!)}',
                        style: text.bodySmall?.copyWith(color: kGrey)),
                ]),
              ]),
            ),
            const Icon(LucideIcons.chevronRight, color: kGrey),
          ]),
        ),
      ),
    );
  }
}
