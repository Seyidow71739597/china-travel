import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';

/// Soru ekleme / düzenleme: başlık, açıklama, tür, seçenekler (ya da sayı birimi), grup, etiket, öncelik, zorunlu.
class QuestionEditorScreen extends StatefulWidget {
  const QuestionEditorScreen({super.key, this.templateId, this.locationId});

  /// null ise yeni soru.
  final String? templateId;

  /// Yer ekranından açıldıysa: yeni soru yalnız bu yere ait olur; kütüphane sorusu
  /// düzenlenirse yalnız bu yer için kopyalanır.
  final String? locationId;

  @override
  State<QuestionEditorScreen> createState() => _QuestionEditorScreenState();
}

class _QuestionEditorScreenState extends State<QuestionEditorScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _tags = TextEditingController();
  final _unit = TextEditingController();
  final _reject = TextEditingController();
  final _accept = TextEditingController();
  AnswerType type = AnswerType.yesNo;
  QuestionPriority priority = QuestionPriority.none;
  bool required = false;
  String? groupId;

  /// Seçenekler: id ('' = yeni) ve metin.
  final options = <(String, TextEditingController)>[];
  bool tried = false;
  QuestionTemplate? original;

  static bool _isChoice(AnswerType t) => t == AnswerType.singleChoice || t == AnswerType.multiChoice;

  @override
  void initState() {
    super.initState();
    final id = widget.templateId;
    final t = id == null ? null : context.read<AppController>().qa.templateById(id);
    original = t;
    if (t != null) {
      _title.text = t.title;
      _desc.text = t.description;
      _tags.text = t.tags.join(', ');
      _unit.text = t.unit;
      _reject.text = t.reject;
      _accept.text = t.accept;
      type = t.type;
      priority = t.priority;
      required = t.required;
      groupId = t.groupId;
      options.addAll([for (final o in t.options) (o.id, TextEditingController(text: o.label))]);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _desc, _tags, _unit, _reject, _accept, for (final o in options) o.$2]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setType(AnswerType t) => setState(() {
        type = t;
        while (_isChoice(t) && options.length < 2) {
          options.add(('', TextEditingController()));
        }
      });

  List<String> get _optionLabels => [
        for (final o in options)
          if (o.$2.text.trim().isNotEmpty) o.$2.text.trim()
      ];

  bool get _titleOk => _title.text.trim().isNotEmpty;
  bool get _optionsOk => !_isChoice(type) || _optionLabels.length >= 2;

  Future<void> _save() async {
    setState(() => tried = true);
    if (!_titleOk || !_optionsOk) return;
    final qa = context.read<AppController>().qa;
    final tags = [
      for (final x in _tags.text.split(','))
        if (x.trim().isNotEmpty) x.trim()
    ];
    final o = original;
    if (o == null) {
      await qa.createTemplate(
        title: _title.text,
        type: type,
        description: _desc.text,
        options: _optionLabels,
        groupId: groupId,
        tags: tags,
        priority: priority,
        required: required,
        locationOnly: widget.locationId,
        unit: _unit.text,
        reject: _reject.text,
        accept: _accept.text,
      );
    } else {
      final edited = o.copyWith(
        title: _title.text,
        description: _desc.text.trim(),
        type: type,
        options: _isChoice(type) ? [for (final x in options) ChoiceOption(x.$1, x.$2.text)] : const [],
        groupId: () => groupId,
        tags: tags,
        priority: priority,
        required: required,
        unit: type == AnswerType.number ? _unit.text.trim() : '',
        reject: _reject.text.trim(),
        accept: _accept.text.trim(),
      );
      final loc = widget.locationId;
      if (loc != null && o.inLibrary) {
        await qa.editForLocationOnly(loc, edited);
      } else {
        await qa.updateTemplate(edited);
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
        child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: kGrey)),
      );

  ChoiceChip _chip(Key key, Widget label, bool selected, VoidCallback onTap, {Widget? avatar}) => ChoiceChip(
        key: key,
        avatar: avatar,
        label: label,
        selected: selected,
        showCheckmark: false,
        selectedColor: kBlue,
        labelStyle: TextStyle(color: selected ? Colors.white : kText),
        onSelected: (_) => onTap(),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final groups = context.watch<AppController>().qa.groups;
    return Scaffold(
      appBar: AppBar(title: Text(original == null ? l.qaNewQuestion : l.qaEditQuestion)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('qe-save'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: Text(l.save),
          ),
        ),
      ),
      body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              key: const ValueKey('qe-title'),
              controller: _title,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => tried ? setState(() {}) : null,
              decoration: InputDecoration(
                labelText: l.qaQuestionTitle,
                errorText: tried && !_titleOk ? l.qaTitleRequired : null,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('qe-desc'),
              controller: _desc,
              maxLines: null,
              decoration: InputDecoration(labelText: l.qaDescription),
            ),
            // isteğe bağlı kabul ölçütleri: görüşmede ✗ / ✓ tablosu olarak görünür
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('qe-reject'),
              controller: _reject,
              maxLines: null,
              decoration: InputDecoration(labelText: l.critReject),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('qe-accept'),
              controller: _accept,
              maxLines: null,
              decoration: InputDecoration(labelText: l.critAccept),
            ),
            _section(l.qaAnswerType),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in AnswerType.values)
                _chip(ValueKey('qe-type-${t.name}'), Text(answerTypeLabel(l, t)), type == t, () => _setType(t),
                    avatar: Icon(answerTypeIcon(t), size: 16, color: type == t ? Colors.white : kBlue)),
            ]),
            if (_isChoice(type)) ...[
              _section(l.qaOptions),
              for (var i = 0; i < options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    key: ValueKey('qe-opt-$i'),
                    controller: options[i].$2,
                    onChanged: (_) => tried ? setState(() {}) : null,
                    decoration: InputDecoration(
                      labelText: l.qaOptionN(i + 1),
                      suffixIcon: IconButton(
                        key: ValueKey('qe-opt-del-$i'),
                        icon: const Icon(Icons.close, color: kGrey),
                        onPressed: () => setState(() => options.removeAt(i).$2.dispose()),
                      ),
                    ),
                  ),
                ),
              if (tried && !_optionsOk)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(l.qaOptionsMin, style: const TextStyle(color: Color(0xFFDC2626))),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('qe-opt-add'),
                  onPressed: () => setState(() => options.add(('', TextEditingController()))),
                  icon: const Icon(Icons.add),
                  label: Text(l.qaAddOption),
                ),
              ),
            ],
            if (type == AnswerType.number) ...[
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('qe-unit'),
                controller: _unit,
                decoration: InputDecoration(labelText: l.qaUnit, hintText: 'kg, m, kW'),
              ),
            ],
            _section(l.qaGroup),
            DropdownButtonFormField<String?>(
              key: const ValueKey('qe-group'),
              initialValue: groups.any((g) => g.id == groupId) ? groupId : null,
              items: [
                DropdownMenuItem(value: null, child: Text(l.qaNoGroup)),
                for (final g in groups) DropdownMenuItem(value: g.id, child: Text(g.name)),
              ],
              onChanged: (v) => setState(() => groupId = v),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('qe-tags'),
              controller: _tags,
              decoration: InputDecoration(labelText: l.qaTags, hintText: l.qaTagsHint),
            ),
            _section(l.qaPriority),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in QuestionPriority.values)
                _chip(ValueKey('qe-prio-${p.name}'), Text(priorityLabel(l, p)), priority == p,
                    () => setState(() => priority = p)),
            ]),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const ValueKey('qe-required'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.qaRequired),
              value: required,
              onChanged: (v) => setState(() => required = v),
            ),
          ])),
    );
  }
}
