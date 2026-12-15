import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../state/qa_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';
import 'question_picker.dart';
import 'visit_row.dart';
import 'visit_screen.dart';

void _openVisit(BuildContext context, String visitId, [String? questionId]) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => VisitScreen(visitId: visitId, focusQuestionId: questionId)));

/// Yer seçmeden görüşme: sorular (grup seçimiyle) ve isteğe bağlı ad seçilir, görüşme hemen açılır.
Future<void> _startFreeVisit(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final qa = context.read<AppController>().qa;
  final picked = await showQuestionPicker(context,
      choices: (qa) => qa.libraryQuestions,
      keyPrefix: 'qpick',
      heading: l.freeVisitPick,
      addLabel: l.freeVisitStart,
      withTitle: true);
  if (picked == null || picked.ids.isEmpty) return;
  final v = await qa.startFreeVisit(title: picked.title, templateIds: picked.ids);
  if (context.mounted) _openVisit(context, v.id);
}

/// Bütün duşuşyklar (en yeni önce) ve soru, cevap, not, etiket, grup, yer adında genel arama.
class VisitsTab extends StatefulWidget {
  const VisitsTab({super.key});

  @override
  State<VisitsTab> createState() => _VisitsTabState();
}

class _VisitsTabState extends State<VisitsTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final query = _search.text.trim();
    final visits = [...qa.visits]..sort((a, b) => b.plannedAt.compareTo(a.plannedAt));
    final hits = query.isEmpty ? const <QaHit>[] : qa.search(query);

    final Widget list;
    if (query.isEmpty) {
      list = visits.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(32),
              child: Text(l.lqNoVisits, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
            )
          : Column(children: [
              for (final v in visits) VisitRow(key: ValueKey('qa-visit-${v.id}'), visit: v, showPlace: true),
            ]);
    } else if (hits.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.all(32),
        child: Text(l.notFound, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
      );
    } else {
      list = Column(children: [
        for (final h in hits)
          if (qa.visitById(h.visitId) case final v?)
            if (v.questions.where((q) => q.id == h.questionId).firstOrNull case final q?)
              Card(
                key: ValueKey('qa-hit-${v.id}-${q.id}'),
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: ListTile(
                  onTap: () => _openVisit(context, v.id, q.id),
                  leading: Icon(answerTypeIcon(q.type), color: kBlue),
                  title: Text(q.title),
                  subtitle: Text(
                    '${answerText(l, q)}\n${[
                      if (v.locationName.isNotEmpty) v.locationName,
                      v.title.isEmpty ? l.visitUntitled : v.title,
                      formatDate(v.plannedAt),
                    ].join(' · ')}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                ),
              ),
      ]);
    }

    return ListView(key: const ValueKey('qa-visits-list'), padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: FilledButton.icon(
          key: const ValueKey('qa-free-visit'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _startFreeVisit(context),
          icon: const Icon(LucideIcons.play),
          label: Text(l.freeVisitNew),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: TextField(
          key: const ValueKey('qa-visit-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(LucideIcons.search, color: kGrey),
            hintText: l.qaVisitSearchHint,
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(icon: const Icon(LucideIcons.x, color: kGrey), onPressed: () => setState(_search.clear)),
          ),
        ),
      ),
      list,
    ]);
  }
}

/// Garaşylýan işler (täzeden gerek, ýerine ýetirilmedik), möhleti ýakyn olan önce.
class FollowUpsTab extends StatelessWidget {
  const FollowUpsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final items = qa.pendingFollowUps;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (items.isEmpty) {
      return Center(child: Text(l.qaNoFollowUps, style: const TextStyle(color: kGrey)));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(0, 12, 0, 24), children: [
      for (final it in items)
        Card(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: InkWell(
            key: ValueKey('qa-follow-${it.question.id}'),
            borderRadius: BorderRadius.circular(kCardRadius),
            onTap: () => _openVisit(context, it.visit.id, it.question.id),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Checkbox(
                  key: ValueKey('qa-follow-done-${it.question.id}'),
                  value: false,
                  onChanged: (_) => qa.setFollowUp(it.visit.id, it.question.id, done: true),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 10),
                    Text(it.question.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (it.question.answer.followUpNote.isNotEmpty) Text(it.question.answer.followUpNote),
                    const SizedBox(height: 4),
                    Wrap(spacing: 8, children: [
                      Text(it.visit.locationName, style: const TextStyle(color: kGrey, fontSize: 12)),
                      if (it.question.answer.followUpDate case final d?)
                        Text(
                          '${l.followUpDate}: ${formatDate(d)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: d.isBefore(today) ? const Color(0xFFDC2626) : kGrey,
                          ),
                        ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}
