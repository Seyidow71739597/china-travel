import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/library.dart';
import '../../services/export_service.dart';
import '../../state/app_controller.dart';
import '../files/document_viewer.dart';
import '../labels.dart';
import '../theme.dart';

typedef Made = ({LibraryDoc doc, Uint8List bytes});

String _mime(String ext) => switch (ext) {
      'xlsx' => xlsxMime,
      'pptx' => pptxMime,
      _ => docxMime,
    };

/// Hasabat taýýar: açmak, telefona saklamak ýa-da ýapmak (faýl eýýäm Kitaphanada).
Future<void> showReportReady(BuildContext context, Made r) async {
  final l = AppLocalizations.of(context)!;
  final app = context.read<AppController>();
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(l.rpReady(r.doc.originalFileName)),
      actions: [
        TextButton(
          key: const ValueKey('rp-open'),
          onPressed: () {
            Navigator.pop(ctx);
            openDocument(context, r.doc);
          },
          child: Text(l.formWordOpen),
        ),
        TextButton(
          key: const ValueKey('rp-save'),
          onPressed: () async {
            final ok = await app.saveFileAs(r.doc.originalFileName, r.bytes, _mime(r.doc.ext));
            if (ctx.mounted) Navigator.pop(ctx);
            if (ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.formWordSaved)));
            }
          },
          child: Text(l.formWordSave),
        ),
        FilledButton(key: const ValueKey('rp-close'), onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
      ],
    ),
  );
}

/// Taýýarlaýar we netijäni görkezýär; taýýarlap bolmasa [failText] habary.
Future<void> runReport(BuildContext context, Future<Made?> Function() make, {String? failText}) async {
  final r = await make();
  if (!context.mounted) return;
  if (r == null) {
    if (failText != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failText)));
    return;
  }
  await showReportReady(context, r);
}

/// «Hasabatlar» kartı: taslama (Excel, PowerPoint) ýa-da liniýa (Word nusga, karar, Excel, PowerPoint).
class ReportsCard extends StatelessWidget {
  const ReportsCard({super.key, required this.projectId, this.lineId});
  final String projectId;
  final String? lineId;

  Future<void> _open(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final app = context.read<AppController>();
    final proc = app.procurement;
    final project = proc.projectById(projectId);
    final line = lineId == null ? null : proc.lineById(lineId!);
    if (project == null) return;
    final name = line == null ? project.name : '${project.name} - ${line.name}';
    final t = reportText(l);
    Widget tile(String key, IconData icon, String title, Future<Made?> Function() make, {String? fail}) => ListTile(
          key: ValueKey(key),
          leading: Icon(icon, color: kBlue),
          title: Text(title),
          onTap: () {
            Navigator.pop(context);
            runReport(context, make, failText: fail);
          },
        );
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (line != null) ...[
            tile('rp-word-template', LucideIcons.fileText, l.rpWordTemplate, () {
              final v = proc.currentVersion(line.id);
              return app.makeLineTemplateWord(line.id, wordLabels(l),
                  fileName: '${l.formTitle} - ${line.name} - v${v?.no ?? 0}');
            }, fail: l.formWordNoVersion),
            tile('rp-word-decision', LucideIcons.trophy, l.rpWordDecision,
                () => app.makeDecisionWord(line.id, t, fileName: '${l.decTitle} - ${line.name}')),
          ],
          tile('rp-excel', LucideIcons.sheet, l.rpExcel,
              () => app.makeExcel(projectId, t, lineId: lineId, fileName: '${l.cmpTitle} - $name')),
          tile('rp-pptx', LucideIcons.presentation, l.rpPptx,
              () => app.makePresentation(projectId, t, lineId: lineId, fileName: name)),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey(lineId == null ? 'project-reports' : 'line-reports'),
        leading: const Icon(LucideIcons.fileChartColumn, color: kBlue),
        title: Text(l.rpReports),
        subtitle: Text(lineId == null ? 'Excel · PowerPoint' : 'Word · Excel · PowerPoint'),
        trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
        onTap: () => _open(context),
      ),
    );
  }
}
