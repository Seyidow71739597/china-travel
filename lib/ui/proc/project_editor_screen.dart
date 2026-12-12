import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../files/file_format.dart';
import '../theme.dart';

/// Taslama goşmak / üýtgetmek: ad (zorunlu), belgi (täze taslamada teklip), düşündiriş, möhlet.
class ProjectEditorScreen extends StatefulWidget {
  const ProjectEditorScreen({super.key, this.projectId});
  final String? projectId;

  @override
  State<ProjectEditorScreen> createState() => _ProjectEditorScreenState();
}

class _ProjectEditorScreenState extends State<ProjectEditorScreen> {
  late final _proc = context.read<AppController>().procurement;
  late final _p = widget.projectId == null ? null : _proc.projectById(widget.projectId!);
  late final _name = TextEditingController(text: _p?.name);
  late final _ref = TextEditingController(text: _p?.refNo ?? _proc.suggestRefNo());
  late final _desc = TextEditingController(text: _p?.description);
  late DateTime? deadline = _p?.deadline;
  bool nameError = false;

  @override
  void dispose() {
    for (final c in [_name, _ref, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: deadline ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (d != null) setState(() => deadline = d);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => nameError = true);
      return;
    }
    final p = _p;
    if (p == null) {
      await _proc.createProject(name: _name.text, description: _desc.text, refNo: _ref.text, deadline: deadline);
    } else {
      await _proc.updateProject(p.id,
          name: _name.text, description: _desc.text, refNo: _ref.text, deadline: () => deadline);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(_p == null ? l.procNewProject : l.procEditProject)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('pe-save'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: Text(l.save),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          TextField(
            key: const ValueKey('pe-name'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l.procName, errorText: nameError ? l.procName : null),
            onChanged: (_) {
              if (nameError) setState(() => nameError = false);
            },
          ),
          TextField(
            key: const ValueKey('pe-ref'),
            controller: _ref,
            decoration: InputDecoration(labelText: l.procRef),
          ),
          TextField(
            key: const ValueKey('pe-desc'),
            controller: _desc,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(labelText: l.procDescription),
          ),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('pe-deadline'),
                onPressed: _pickDeadline,
                icon: const Icon(LucideIcons.calendarClock),
                label: Text(deadline == null ? l.procNoDeadline : '${l.procDeadline}: ${formatDate(deadline!)}'),
              ),
            ),
            if (deadline != null)
              IconButton(
                key: const ValueKey('pe-deadline-clear'),
                icon: const Icon(LucideIcons.x, color: kGrey),
                onPressed: () => setState(() => deadline = null),
              ),
          ]),
        ]),
      ),
    );
  }
}
