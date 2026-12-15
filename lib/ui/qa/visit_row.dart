import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';
import 'qa_widgets.dart';
import 'visit_screen.dart';

/// Duşuşyk satırı: ad, durum, sene, ilerleme; dokununca açılır, menüden onaylı silinir.
class VisitRow extends StatelessWidget {
  const VisitRow(
      {super.key, required this.visit, this.showPlace = false, this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 8)});
  final Visit visit;
  final EdgeInsetsGeometry margin;

  /// Bütün duşuşyklar listesinde yer adı da görünür.
  final bool showPlace;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final p = visit.progress;
    final color = visitStatusColor(visit.status);
    final line = visit.proc == null ? null : context.read<AppController>().procurement.lineById(visit.proc!.lineId);
    return Card(
      margin: margin,
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: () =>
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VisitScreen(visitId: visit.id))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(LucideIcons.briefcaseBusiness, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(visit.title.isEmpty ? l.visitUntitled : visit.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  QaBadge(label: visitStatusLabel(l, visit.status), color: color),
                  if (line != null)
                    QaBadge(
                        key: ValueKey('visit-proc-${visit.id}'),
                        label: l.lvBadge(line.name),
                        color: kBlue,
                        icon: LucideIcons.shoppingCart),
                  if (showPlace) Text(visit.locationName, style: const TextStyle(color: kGrey, fontSize: 12)),
                  Text(formatDate(visit.plannedAt), style: const TextStyle(color: kGrey, fontSize: 12)),
                  Text(
                      visit.proc == null
                          ? '${p.completed}/${p.total}'
                          : '${p.completed}/${p.total} · ✓${p.accepted} ✗${p.rejected}',
                      style: const TextStyle(color: kGrey, fontSize: 12)),
                ]),
              ]),
            ),
            PopupMenuButton<String>(
              key: ValueKey('lq-visit-menu-${visit.id}'),
              icon: const Icon(LucideIcons.ellipsisVertical, color: kGrey, size: 20),
              onSelected: (_) async {
                final qa = context.read<AppController>().qa;
                if (await confirmQaDelete(context, l.visitDeleteConfirm)) await qa.deleteVisit(visit.id);
              },
              itemBuilder: (_) => [
                PopupMenuItem(key: const ValueKey('lq-visit-delete'), value: 'delete', child: Text(l.delete)),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}
