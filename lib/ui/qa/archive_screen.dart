import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';

/// Pozulan (arhiwlenen) kitaphana soraglary; «Dikelt» kitaphana gaýtarýar, köne ýer baglanyşyklary gaýtmaýar.
class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final items = qa.archivedQuestions;
    return Scaffold(
      appBar: AppBar(title: Text(l.qaArchive)),
      body: items.isEmpty
          ? Center(
              key: const ValueKey('qa-archive-empty'),
              child: Text(l.qaArchiveEmpty, style: const TextStyle(color: kGrey)),
            )
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              for (final q in items)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(answerTypeIcon(q.type), color: kGrey),
                    title: Text(q.title),
                    subtitle: Text(answerTypeLabel(l, q.type)),
                    trailing: TextButton.icon(
                      key: ValueKey('qa-restore-${q.id}'),
                      onPressed: () => qa.restoreTemplate(q.id),
                      icon: const Icon(LucideIcons.archiveRestore, size: 18),
                      label: Text(l.qaRestore),
                    ),
                  ),
                ),
            ]),
    );
  }
}
