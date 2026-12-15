import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../../services/library_search.dart' show fold;
import '../../state/app_controller.dart';
import '../../state/qa_controller.dart';
import '../labels.dart';
import '../theme.dart';
import 'question_editor_screen.dart';

/// Seçilen soruların idleri (seçim sırasıyla) ve isteğe bağlı ad.
typedef PickedQuestions = ({List<String> ids, String title});

/// Soru seçme listesi: açılıp kapanan gruplar, grup başında «hepsini seç» kutusu, harf farkını
/// önemsemeyen canlı arama. Birden çok grup varsa gruplar kapalı başlar; arama yapılırken eşleşen
/// gruplar açıktır. [exclude] zaten eklenmiş sorular: işaretli görünür, seçilemez.
/// [choices] her çizimde denetleyiciden okunur ([allowNew] ile eklenen soru hemen görünür).
/// Anahtarlar: `$keyPrefix-<soruId>`, `$keyPrefix-group-<grupId|none>`, `$keyPrefix-toggle-<grupId|none>`,
/// `$keyPrefix-expand-all`, `$keyPrefix-search`, `$keyPrefix-title` ([withTitle]), `$keyPrefix-new`, `$keyPrefix-add`.
Future<PickedQuestions?> showQuestionPicker(
  BuildContext context, {
  required List<QuestionTemplate> Function(QaController qa) choices,
  required String keyPrefix,
  required String heading,
  required String Function(int n) addLabel,
  bool withTitle = false,
  Set<String> exclude = const {},
  bool allowNew = false,
  String? emptyText,
}) =>
    showModalBottomSheet<PickedQuestions>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Picker(
        choices: choices,
        keyPrefix: keyPrefix,
        heading: heading,
        addLabel: addLabel,
        withTitle: withTitle,
        exclude: exclude,
        allowNew: allowNew,
        emptyText: emptyText,
      ),
    );

class _Picker extends StatefulWidget {
  const _Picker({
    required this.choices,
    required this.keyPrefix,
    required this.heading,
    required this.addLabel,
    required this.withTitle,
    required this.exclude,
    required this.allowNew,
    required this.emptyText,
  });

  final List<QuestionTemplate> Function(QaController qa) choices;
  final String keyPrefix;
  final String heading;
  final String Function(int n) addLabel;
  final bool withTitle;
  final Set<String> exclude;
  final bool allowNew;
  final String? emptyText;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final _search = TextEditingController();
  final _title = TextEditingController();
  final _selected = <String>{};

  /// Açık gruplar; ilk çizimde belirlenir.
  Set<String>? _open;

  @override
  void dispose() {
    _search.dispose();
    _title.dispose();
    super.dispose();
  }

  static String _n(String s) => fold(s).replaceAll(RegExp(r'\s+'), ' ').trim();

  bool _matches(QuestionTemplate q, String query) =>
      query.isEmpty || [q.title, q.reject, q.accept, ...q.tags].any((s) => _n(s).contains(query));

  bool _taken(String id) => widget.exclude.contains(id) || _selected.contains(id);

  void _toggleGroup(List<QuestionTemplate> qs) => setState(() {
        final free = [
          for (final q in qs)
            if (!widget.exclude.contains(q.id)) q.id
        ];
        final all = free.every(_selected.contains);
        all ? _selected.removeAll(free) : _selected.addAll(free);
      });

  Widget _header(String key, String name, List<QuestionTemplate> qs, bool open, bool searching) {
    final p = widget.keyPrefix;
    final free = [
      for (final q in qs)
        if (!widget.exclude.contains(q.id)) q.id
    ];
    final value = free.isEmpty || free.every(_selected.contains) ? true : (free.any(_selected.contains) ? null : false);
    void toggleOpen() => setState(() => open ? _open!.remove(key) : _open!.add(key));
    return Material(
      color: kIconBg,
      child: InkWell(
        onTap: searching ? null : toggleOpen,
        child: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(children: [
            Checkbox(
              key: ValueKey('$p-group-$key'),
              tristate: true,
              value: value,
              onChanged: free.isEmpty ? null : (_) => _toggleGroup(qs),
            ),
            Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
            Text('${qs.where((q) => _taken(q.id)).length}/${qs.length}', style: const TextStyle(color: kGrey)),
            IconButton(
              key: ValueKey('$p-toggle-$key'),
              icon: Icon(open ? LucideIcons.chevronDown : LucideIcons.chevronRight, color: kGrey),
              onPressed: searching ? null : toggleOpen,
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final qa = context.watch<AppController>().qa;
    final choices = widget.choices(qa);
    final groups = qa.groups;
    final p = widget.keyPrefix;
    final query = _n(_search.text);
    final searching = query.isNotEmpty;
    final visible = choices.where((q) => _matches(q, query)).toList();
    // grup sırası: kütüphanedeki gruplar, en sonda grupsuzlar
    final known = {for (final g in groups) g.id};
    List<QuestionTemplate> of(bool Function(QuestionTemplate) f) => visible.where(f).toList();
    final sections = <(String key, String name, List<QuestionTemplate> qs)>[
      for (final g in groups)
        if (of((q) => q.groupId == g.id) case final qs when qs.isNotEmpty) (g.id, g.name, qs),
      if (of((q) => !known.contains(q.groupId)) case final qs when qs.isNotEmpty) ('none', l.qaNoGroup, qs),
    ];
    if (_open == null && sections.isNotEmpty) _open = sections.length == 1 ? {sections.single.$1} : {};
    final open = _open ?? <String>{};
    final allOpen = sections.every((s) => open.contains(s.$1));
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
              child: Row(children: [
                Expanded(child: Text(widget.heading, style: text.titleMedium)),
                if (widget.allowNew)
                  TextButton.icon(
                    key: ValueKey('$p-new'),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const QuestionEditorScreen())),
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: Text(l.qaNewQuestion),
                  ),
                if (sections.length > 1 && !searching)
                  IconButton(
                    key: ValueKey('$p-expand-all'),
                    tooltip: l.pickExpandAll,
                    icon: Icon(allOpen ? LucideIcons.chevronsDownUp : LucideIcons.chevronsUpDown, color: kGrey),
                    onPressed: () => setState(() => allOpen ? open.clear() : open.addAll(sections.map((s) => s.$1))),
                  ),
              ]),
            ),
            if (choices.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Text(widget.emptyText ?? l.lqPickEmpty, style: const TextStyle(color: kGrey)),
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
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(LucideIcons.x, color: kGrey),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
              ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final (key, name, qs) in sections) ...[
                  _header(key, name, qs, searching || open.contains(key), searching),
                  if (searching || open.contains(key))
                    for (final q in qs)
                      CheckboxListTile(
                        key: ValueKey('$p-${q.id}'),
                        value: _taken(q.id),
                        title: Text(q.title),
                        subtitle: Text(widget.exclude.contains(q.id)
                            ? l.formInForm
                            : [
                                answerTypeLabel(l, q.type),
                                if (q.unit.isNotEmpty) q.unit,
                                if (q.hasCriteria) '✗ / ✓',
                              ].join(' · ')),
                        onChanged: widget.exclude.contains(q.id)
                            ? null
                            : (on) => setState(() => on == true ? _selected.add(q.id) : _selected.remove(q.id)),
                      ),
                ],
              ]),
            ),
            if (choices.isNotEmpty) ...[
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
