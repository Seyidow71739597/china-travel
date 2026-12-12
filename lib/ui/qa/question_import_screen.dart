import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../services/question_import.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';

/// Soraglar → «Resminamadan sorag al»: PowerPoint seçtirir; soru varsa inceleme ekranını açar,
/// yoksa nedenini gösterir.
Future<void> startQuestionImport(BuildContext context) async {
  final c = context.read<AppController>();
  final l = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final nav = Navigator.of(context);
  final imp = await c.pickQuestionPptx();
  if (imp == null) return;
  final problem = imp.problem;
  if (problem != null) {
    messenger.showSnackBar(SnackBar(
        content: Text(switch (problem) {
      QuestionImportProblem.notPptx => l.qiNotPptx,
      QuestionImportProblem.unreadable => l.qiUnreadable,
      QuestionImportProblem.noQuestions => l.qiNoQuestions,
    })));
    return;
  }
  final n = await nav.push<int>(MaterialPageRoute(builder: (_) => QuestionImportScreen(imp: imp)));
  if (n != null) messenger.showSnackBar(SnackBar(content: Text(l.qiAdded(n))));
}

/// Belgeden okunan sorular: seçim, metin düzeltme, grup ve cevap türü. Onaylanınca eklenen sayıyla kapanır.
class QuestionImportScreen extends StatefulWidget {
  const QuestionImportScreen({super.key, required this.imp});
  final QuestionImport imp;

  @override
  State<QuestionImportScreen> createState() => _QuestionImportScreenState();
}

class _QuestionImportScreenState extends State<QuestionImportScreen> {
  late final _group = TextEditingController(text: widget.imp.groupName);
  late final _texts = [for (final i in widget.imp.items) i.text];
  late final _on = [for (final i in widget.imp.items) !i.exists];
  var _type = AnswerType.longText;
  var _saving = false;

  @override
  void dispose() {
    _group.dispose();
    super.dispose();
  }

  int get _count => _on.where((x) => x).length;

  Future<void> _edit(int i) async {
    final l = AppLocalizations.of(context)!;
    final ctl = TextEditingController(text: _texts[i]);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.qaEditQuestion),
        content: TextField(key: const ValueKey('qi-edit-field'), controller: ctl, maxLines: null, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(
              key: const ValueKey('qi-edit-save'), onPressed: () => Navigator.pop(ctx, ctl.text), child: Text(l.save)),
        ],
      ),
    );
    if (v != null && v.trim().isNotEmpty) setState(() => _texts[i] = v.trim());
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final items = widget.imp.items;
    final n = await context.read<AppController>().qa.importQuestions(
      groupName: _group.text,
      type: _type,
      items: [
        for (var i = 0; i < items.length; i++)
          if (_on[i])
            QuestionImportItem(
                section: items[i].section, text: _texts[i], reject: items[i].reject, accept: items[i].accept)
      ],
    );
    if (mounted) Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final items = widget.imp.items;
    final rows = <Widget>[];
    String? section;
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      if (it.section != section) {
        section = it.section;
        if (section.isNotEmpty) {
          rows.add(Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(section, style: const TextStyle(fontWeight: FontWeight.w700, color: kBlue)),
          ));
        }
      }
      rows.add(Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: CheckboxListTile(
          key: ValueKey('qi-check-$i'),
          value: _on[i],
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (v) => setState(() => _on[i] = v ?? false),
          title: Text(_texts[i]),
          subtitle: it.exists || it.reject.isNotEmpty || it.accept.isNotEmpty
              ? Text(
                  [
                    if (it.reject.isNotEmpty) '✗ ${it.reject}',
                    if (it.accept.isNotEmpty) '✓ ${it.accept}',
                    if (it.exists) l.qiExists,
                  ].join('\n'),
                  style: const TextStyle(color: kGrey))
              : null,
          secondary: IconButton(
            key: ValueKey('qi-edit-$i'),
            tooltip: l.qaEditQuestion,
            icon: const Icon(LucideIcons.pencil, size: 20, color: kGrey),
            onPressed: () => _edit(i),
          ),
        ),
      ));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.qiTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(l.qiHint, style: const TextStyle(color: kGrey)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              key: const ValueKey('qi-group'),
              controller: _group,
              decoration: InputDecoration(labelText: l.qaGroup),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: DropdownButtonFormField<AnswerType>(
              key: const ValueKey('qi-type'),
              initialValue: _type,
              decoration: InputDecoration(labelText: l.qaAnswerType),
              items: [
                for (final t in AnswerType.values)
                  if (t != AnswerType.singleChoice && t != AnswerType.multiChoice)
                    DropdownMenuItem(value: t, child: Text(answerTypeLabel(l, t))),
              ],
              onChanged: (t) => setState(() => _type = t ?? _type),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Wrap(children: [
              TextButton(
                  key: const ValueKey('qi-all'),
                  onPressed: () => setState(() => _on.fillRange(0, _on.length, true)),
                  child: Text(l.qiAll)),
              TextButton(
                  key: const ValueKey('qi-none'),
                  onPressed: () => setState(() => _on.fillRange(0, _on.length, false)),
                  child: Text(l.qiNone)),
            ]),
          ),
          ...rows,
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            key: const ValueKey('qi-confirm'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _count == 0 || _saving ? null : _confirm,
            child: Text(l.qiAdd(_count)),
          ),
        ),
      ),
    );
  }
}
