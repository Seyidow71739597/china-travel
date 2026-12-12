import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';

/// Seçilen soruların idleri (seçim sırasıyla) ve isteğe bağlı ad.
typedef PickedQuestions = ({List<String> ids, String title});

/// Soru seçme listesi: gruplara ayrılmış, grup başında «hepsini seç» kutusu, arama.
/// Anahtarlar: `$keyPrefix-<soruId>`, `$keyPrefix-group-<grupId|none>`, `$keyPrefix-search`,
/// `$keyPrefix-title` ([withTitle]), `$keyPrefix-add`.
Future<PickedQuestions?> showQuestionPicker(
  BuildContext context, {
  required List<QuestionTemplate> choices,
  required String keyPrefix,
  required String heading,
  required String Function(int n) addLabel,
  bool withTitle = false,
}) =>
    showModalBottomSheet<PickedQuestions>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _Picker(choices: choices, keyPrefix: keyPrefix, heading: heading, addLabel: addLabel, withTitle: withTitle),
    );

class _Picker extends StatefulWidget {
  const _Picker(
      {required this.choices,
      required this.keyPrefix,
      required this.heading,
      required this.addLabel,
      required this.withTitle});

  final List<QuestionTemplate> choices;
  final String keyPrefix;
  final String heading;
  final String Function(int n) addLabel;
  final bool withTitle;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final _search = TextEditingController();
  final _title = TextEditingController();
  final _selected = <String>{};

  @override
  void dispose() {
    _search.dispose();
    _title.dispose();
    super.dispose();
  }

  static String _n(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  bool _matches(QuestionTemplate q, String query) =>
      query.isEmpty || [q.title, q.reject, q.accept, ...q.tags].any((s) => _n(s).contains(query));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final groups = context.read<AppController>().qa.groups;
    final p = widget.keyPrefix;
    final query = _n(_search.text);
    final visible = widget.choices.where((q) => _matches(q, query)).toList();
    // grup sırası: kütüphanedeki gruplar, en sonda grupsuzlar
    final known = {for (final g in groups) g.id};
    final sections = <(String key, String name, List<QuestionTemplate> qs)>[
      for (final g in groups)
        if (visible.where((q) => q.groupId == g.id).toList() case final qs when qs.isNotEmpty) (g.id, g.name, qs),
      if (visible.where((q) => !known.contains(q.groupId)).toList() case final qs when qs.isNotEmpty)
        ('none', l.qaNoGroup, qs),
    ];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(widget.heading, style: Theme.of(context).textTheme.titleMedium),
            ),
            if (widget.choices.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Text(l.lqPickEmpty, style: const TextStyle(color: kGrey)),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: TextField(
                  key: ValueKey('$p-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(LucideIcons.search, color: kGrey),
                    hintText: l.qaSearchHint,
                  ),
                ),
              ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final (key, name, qs) in sections) ...[
                  CheckboxListTile(
                    key: ValueKey('$p-group-$key'),
                    tristate: true,
                    value: qs.every((q) => _selected.contains(q.id))
                        ? true
                        : (qs.any((q) => _selected.contains(q.id)) ? null : false),
                    title: Text('$name (${qs.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
                    tileColor: kIconBg,
                    onChanged: (_) => setState(() {
                      final all = qs.every((q) => _selected.contains(q.id));
                      for (final q in qs) {
                        all ? _selected.remove(q.id) : _selected.add(q.id);
                      }
                    }),
                  ),
                  for (final q in qs)
                    CheckboxListTile(
                      key: ValueKey('$p-${q.id}'),
                      value: _selected.contains(q.id),
                      title: Text(q.title),
                      subtitle:
                          Text(q.hasCriteria ? '${answerTypeLabel(l, q.type)} · ✗ / ✓' : answerTypeLabel(l, q.type)),
                      onChanged: (on) => setState(() => on == true ? _selected.add(q.id) : _selected.remove(q.id)),
                    ),
                ],
              ]),
            ),
            if (widget.choices.isNotEmpty) ...[
              if (widget.withTitle)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    key: ValueKey('$p-title'),
                    controller: _title,
                    decoration: InputDecoration(labelText: l.freeVisitTitle),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  key: ValueKey('$p-add'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: _selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, (ids: _selected.toList(), title: _title.text)),
                  child: Text(widget.addLabel(_selected.length)),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
