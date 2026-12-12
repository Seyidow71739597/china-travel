import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import 'qa_widgets.dart';

/// Kullanıcının soru grupları: ekle, adını/açıklamasını değiştir, sil (hazır grup yok).
class GroupManagerScreen extends StatelessWidget {
  const GroupManagerScreen({super.key});

  Future<(String, String)?> _ask(BuildContext context, String title, [QuestionGroup? g]) =>
      showDialog<(String, String)>(context: context, builder: (_) => _GroupDialog(title: title, group: g));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final questions = qa.libraryQuestions;
    return Scaffold(
      appBar: AppBar(title: Text(l.qaGroups)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('qa-group-add'),
        onPressed: () async {
          final r = await _ask(context, l.qaNewGroup);
          if (r != null) await qa.createGroup(r.$1, description: r.$2);
        },
        icon: const Icon(LucideIcons.plus),
        label: Text(l.qaNewGroup),
      ),
      body: qa.groups.isEmpty
          ? Center(child: Text(l.qaGroupsEmpty, style: const TextStyle(color: kGrey)))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
              for (final g in qa.groups)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(LucideIcons.folder, color: kBlue),
                    title: Text(g.name),
                    subtitle: Text([
                      if (g.description.isNotEmpty) g.description,
                      '${questions.where((q) => q.groupId == g.id).length}',
                    ].join(' · ')),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        key: ValueKey('qa-group-edit-${g.id}'),
                        tooltip: l.qaEditGroup,
                        icon: const Icon(LucideIcons.pencil, size: 20, color: kGrey),
                        onPressed: () async {
                          final r = await _ask(context, l.qaEditGroup, g);
                          if (r != null) await qa.updateGroup(g.id, name: r.$1, description: r.$2);
                        },
                      ),
                      IconButton(
                        key: ValueKey('qa-group-delete-${g.id}'),
                        tooltip: l.delete,
                        icon: const Icon(LucideIcons.trash2, size: 20, color: kGrey),
                        onPressed: () async {
                          if (await confirmQaDelete(context, l.qaDeleteGroupConfirm(g.name))) {
                            await qa.deleteGroup(g.id);
                          }
                        },
                      ),
                    ]),
                  ),
                ),
            ]),
    );
  }
}

class _GroupDialog extends StatefulWidget {
  const _GroupDialog({required this.title, this.group});
  final String title;
  final QuestionGroup? group;

  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  late final _name = TextEditingController(text: widget.group?.name ?? '');
  late final _desc = TextEditingController(text: widget.group?.description ?? '');

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          key: const ValueKey('qa-group-name'),
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: l.qaGroupName),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('qa-group-desc'),
          controller: _desc,
          decoration: InputDecoration(labelText: l.qaDescription),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
          key: const ValueKey('qa-group-save'),
          onPressed: () {
            if (_name.text.trim().isEmpty) return;
            Navigator.pop(context, (_name.text.trim(), _desc.text.trim()));
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
