import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';
import 'qa_widgets.dart';

/// İki duşuşyk yan yana (aynı ya da başka yer): aynı kaynak soru bir satırda (başlık değişse de); farklı cevaplar işaretli.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key, required this.visitA, required this.visitB});
  final String visitA;
  final String visitB;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final a = qa.visitById(visitA), b = qa.visitById(visitB);
    if (a == null || b == null) return Scaffold(appBar: AppBar());
    final rows = qa.compare(visitA, visitB);
    final text = Theme.of(context).textTheme;
    // farklı yerlerin duşuşyklarında başlıkta yer adı da görünür
    final places = a.locationId != b.locationId;
    String name(Visit v) => [
          if (places) v.locationName,
          v.title.isEmpty ? l.visitUntitled : v.title,
          formatDate(v.plannedAt),
        ].join('\n');

    Widget cell(VisitQuestion? q) => Expanded(
          child: Text(q == null ? '—' : answerText(l, q), style: text.bodyMedium),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.compareTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Row(children: [
          Expanded(child: Text(name(a), style: text.labelLarge?.copyWith(color: kGrey))),
          const SizedBox(width: 12),
          Expanded(child: Text(name(b), style: text.labelLarge?.copyWith(color: kGrey))),
        ]),
        const SizedBox(height: 8),
        for (final r in rows)
          Card(
            key: ValueKey('cmp-row-${r.sourceId}'),
            margin: const EdgeInsets.only(bottom: 8),
            shape: r.changed
                ? RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kCardRadius),
                    side: const BorderSide(color: Color(0xFFF59E0B), width: 1.5))
                : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Text((r.b ?? r.a)!.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  if (r.changed)
                    QaBadge(
                        key: ValueKey('cmp-changed-${r.sourceId}'),
                        label: l.compareChanged,
                        color: const Color(0xFFF59E0B)),
                ]),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  cell(r.a),
                  const SizedBox(width: 12),
                  cell(r.b),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}
