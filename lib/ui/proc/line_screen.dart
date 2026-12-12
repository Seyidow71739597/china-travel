import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../qa/qa_widgets.dart';
import '../files/media_widgets.dart';
import '../theme.dart';
import '../files/file_format.dart';
import 'compare_screen.dart';
import 'decision_screen.dart';
import 'evaluation_screen.dart';
import 'line_editor_screen.dart';
import 'questionnaire_screen.dart';
import 'quotes_screen.dart';
import 'reports_ui.dart';
import 'supplier_editor_screen.dart';

/// Liniýa: umumy maglumat we üpjünçi dalaşgärleri (bir taslamada bir üpjünçi diňe bir liniýada).
class LineScreen extends StatelessWidget {
  const LineScreen({super.key, required this.lineId});
  final String lineId;

  Future<void> _addSupplier(BuildContext context, ProductionLine line) async {
    final proc = context.read<AppController>().procurement;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SupplierPicker(line: line),
    );
    if (picked == null || !context.mounted) return;
    var id = picked;
    if (picked == _SupplierPicker.newSupplier) {
      final created =
          await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const SupplierEditorScreen()));
      if (created == null) return;
      id = created;
    }
    await proc.addCandidate(line.id, id);
  }

  Future<void> _delete(BuildContext context, ProductionLine line) async {
    final l = AppLocalizations.of(context)!;
    final proc = context.read<AppController>().procurement;
    if (!await confirmQaDelete(context, l.lineDeleteConfirm(line.name, line.supplierIds.length))) return;
    if (await proc.deleteLine(line.id)) {
      if (context.mounted) Navigator.pop(context);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(proc.hasDecisions(line.id) ? l.lineHasDecision : l.lineHasAnswers)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = proc.lineById(lineId);
    if (line == null) return Scaffold(appBar: AppBar());
    final locked = proc.isProjectLocked(line.projectId);
    final editable = !locked && !line.archived;
    final text = Theme.of(context).textTheme;
    final candidates = proc.candidates(line.id);
    final winner = proc.decisionOf(line.id)?.supplierId;

    Widget info(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: text.bodySmall?.copyWith(color: kGrey)),
            Text(value, style: text.bodyMedium),
          ]),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(line.name),
        actions: [
          IconButton(
            key: const ValueKey('line-edit'),
            tooltip: l.procEditLine,
            icon: const Icon(LucideIcons.pencil),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LineEditorScreen(lineId: line.id))),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('line-menu'),
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (v) => switch (v) {
              'archive' => proc.setLineArchived(line.id, true),
              'restore' => proc.setLineArchived(line.id, false),
              _ => _delete(context, line),
            },
            itemBuilder: (_) => [
              line.archived
                  ? PopupMenuItem(key: const ValueKey('line-restore'), value: 'restore', child: Text(l.qaRestore))
                  : PopupMenuItem(key: const ValueKey('line-archive'), value: 'archive', child: Text(l.procArchive)),
              PopupMenuItem(
                key: const ValueKey('line-delete'),
                value: 'delete',
                child: Text(l.lineDelete, style: const TextStyle(color: Color(0xFFDC2626))),
              ),
            ],
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        if (line.archived || locked)
          Card(
            color: const Color(0xFFFFF7ED),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(spacing: 10, children: [
                const Icon(LucideIcons.lock, color: Color(0xFFF59E0B), size: 20),
                Expanded(child: Text(line.archived ? l.lineArchivedNote : l.procLocked)),
              ]),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(line.name, style: text.titleMedium),
              if (line.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(line.description, style: text.bodyMedium),
              ],
              if (line.requirements.isNotEmpty) info(l.lineRequirements, line.requirements),
              if (line.capacity.isNotEmpty) info(l.lineCapacity, line.capacity),
              if (line.budget != null) info(l.lineBudget, '${formatAmount(line.budget!)} ${line.currency}'.trim()),
            ]),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(top: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const ValueKey('line-form'),
            leading: const Icon(LucideIcons.clipboardList, color: kBlue),
            title: Text(l.formTitle),
            subtitle: Builder(builder: (_) {
              final v = proc.currentVersion(line.id);
              final d = proc.formDraft(line.id);
              return Text([
                v == null ? l.formNoVersion : l.formCurrent(v.no, formatDate(v.publishedAt)),
                if (d != null) l.formDraftBanner(proc.versions(line.id).length + 1),
              ].join('\n'));
            }),
            trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => QuestionnaireScreen(lineId: line.id))),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(top: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const ValueKey('line-compare'),
            leading: const Icon(LucideIcons.columns3, color: kBlue),
            title: Text(l.cmpTitle),
            subtitle: Text(l.cmpCardHint),
            trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
            onTap: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CompareScreen(lineId: line.id))),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(top: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const ValueKey('line-eval'),
            leading: const Icon(LucideIcons.scale, color: kBlue),
            title: Text(l.evTitle),
            subtitle: Builder(builder: (_) {
              final r = proc.evaluationResult(line.id);
              return Text(r.complete ? l.evResult : l.evIncomplete);
            }),
            trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
            onTap: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EvaluationScreen(lineId: line.id))),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(top: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: const ValueKey('line-decision'),
            leading: Icon(LucideIcons.trophy, color: winner == null ? kGrey : kBlue),
            title: Text(l.decTitle),
            subtitle: Text(winner == null ? l.decNone : l.decWinner(proc.supplierById(winner)?.details.name ?? '')),
            trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
            onTap: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DecisionScreen(lineId: line.id))),
          ),
        ),
        ReportsCard(projectId: line.projectId, lineId: line.id),
        const SizedBox(height: 16),
        // dar ekranda (rusça) düwme aşaky setire geçýär
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              Text(l.suppliers, style: text.titleMedium),
              if (editable)
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  key: const ValueKey('line-add-supplier'),
                  onPressed: () => _addSupplier(context, line),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l.supAdd),
                ),
            ]),
        const SizedBox(height: 4),
        if (candidates.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l.supLineEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
          ),
        for (final s in candidates)
          Card(
            shape: winner == s.id
                ? RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kCardRadius), side: const BorderSide(color: kBlue, width: 2))
                : null,
            key: ValueKey('cand-${s.id}'),
            margin: const EdgeInsets.only(top: 8),
            child: Column(children: [
              ListTile(
                leading: Icon(winner == s.id ? LucideIcons.trophy : LucideIcons.building, color: kBlue),
                title: Text(s.details.name),
                subtitle: _subtitle(s.details),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => SupplierEditorScreen(supplierId: s.id))),
                trailing: editable
                    ? IconButton(
                        key: ValueKey('cand-remove-${s.id}'),
                        icon: const Icon(LucideIcons.x, color: kGrey),
                        onPressed: () async {
                          if (await confirmQaDelete(context, l.supRemoveConfirm(s.details.name)) &&
                              !await proc.removeCandidate(line.id, s.id) &&
                              context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(SnackBar(
                                  content: Text(proc.hasDecisions(line.id)
                                      ? l.supInDecision
                                      : proc.hasAnswers(line.id, s.id)
                                          ? l.supHasAnswers
                                          : l.supHasQuotes)));
                          }
                        },
                      )
                    : null,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 4),
                  child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    TextButton.icon(
                      key: ValueKey('quotes-${s.id}'),
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => QuotesScreen(lineId: line.id, supplierId: s.id))),
                      icon: const Icon(LucideIcons.receipt, size: 18),
                      label: Text(l.qtCount(proc.quotes(line.id, s.id).length)),
                    ),
                    if (winner == s.id) QaBadge(label: l.decWinnerBadge, color: kBlue, icon: LucideIcons.trophy),
                  ]),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 8),
        ProcMediaCard(ownerId: line.id, keyPrefix: 'line-media'),
      ]),
    );
  }
}

/// Hytaýça ady we şäher/ýurt (bar bolsa).
Widget? _subtitle(SupplierDetails d) {
  final parts = [
    d.nameZh,
    [d.city, d.country].where((x) => x.isNotEmpty).join(', ')
  ].where((x) => x.isNotEmpty);
  return parts.isEmpty ? null : Text(parts.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis);
}

/// Üpjünçi saýlamak: gözleg, «täze üpjünçi»; başga liniýadaky üpjünçi düşündiriş bilen saýlanmaýar.
class _SupplierPicker extends StatefulWidget {
  const _SupplierPicker({required this.line});
  final ProductionLine line;
  static const newSupplier = '\u0000new';

  @override
  State<_SupplierPicker> createState() => _SupplierPickerState();
}

class _SupplierPickerState extends State<_SupplierPicker> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final line = widget.line;
    final q = query.trim().toLowerCase();
    final list = [
      for (final s in proc.suppliers)
        if (!line.supplierIds.contains(s.id) && (q.isEmpty || supplierMatches(s.details, q))) s,
    ];
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const ValueKey('sp-search'),
            decoration: InputDecoration(prefixIcon: const Icon(LucideIcons.search), hintText: l.supSearchHint),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        ListTile(
          key: const ValueKey('sp-new'),
          leading: const Icon(LucideIcons.plus, color: kBlue),
          title: Text(l.supNew),
          onTap: () => Navigator.pop(context, _SupplierPicker.newSupplier),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(children: [
            for (final s in list)
              Builder(builder: (context) {
                final other = proc.lineOfSupplier(line.projectId, s.id);
                return ListTile(
                  key: ValueKey('sp-${s.id}'),
                  title: Text(s.details.name, style: TextStyle(color: other == null ? null : kGrey)),
                  subtitle: other == null ? _subtitle(s.details) : Text(l.supInLineShort(other.name)),
                  onTap: () async {
                    if (other == null) {
                      Navigator.pop(context, s.id);
                      return;
                    }
                    await showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        content: Text(l.supInOtherLine(other.name)),
                        actions: [
                          TextButton(
                              key: const ValueKey('sp-ok'), onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
                        ],
                      ),
                    );
                  },
                );
              }),
          ]),
        ),
      ]),
    );
  }
}

/// Gözleg: ady (ähli dillerde), şäher, habarlaşmaly adam.
bool supplierMatches(SupplierDetails d, String q) =>
    [d.name, d.nameZh, d.nameEn, d.city, d.contactPerson].any((x) => x.toLowerCase().contains(q));
