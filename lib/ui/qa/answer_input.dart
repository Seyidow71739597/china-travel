import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/app_localizations.dart';
import '../../models/qa.dart';
import '../files/file_format.dart';
import '../theme.dart';

/// Yazarken her tuşta değil, kısa bir duraklamadan sonra kaydeder; ekran kapanırken bekleyeni yazar.
class Debounce {
  Timer? _timer;
  VoidCallback? _pending;

  void call(VoidCallback f) {
    _timer?.cancel();
    _pending = f;
    _timer = Timer(const Duration(milliseconds: 400), flush);
  }

  void flush() {
    _timer?.cancel();
    final p = _pending;
    _pending = null;
    p?.call();
  }
}

/// Cevap değeri girişi, türe göre (Soraglar ziyareti ve Satyn alyş ortak).
/// Anahtarlar: `<keyPrefix>-yes/no/na`, `-text`, `-number`, `-unit`, `-opt-<id>`, `-date`, `-date-clear`.
/// [fixedUnit] verilirse birim sorunun birimidir; birim alanı gösterilmez.
class AnswerValueInput extends StatefulWidget {
  const AnswerValueInput({
    super.key,
    required this.keyPrefix,
    required this.type,
    required this.value,
    required this.onChanged,
    this.options = const [],
    this.fixedUnit,
  });

  final String keyPrefix;
  final AnswerType type;
  final List<ChoiceOption> options;
  final AnswerValue? value;
  final ValueChanged<AnswerValue?> onChanged;
  final String? fixedUnit;

  @override
  State<AnswerValueInput> createState() => _AnswerValueInputState();
}

class _AnswerValueInputState extends State<AnswerValueInput> {
  late final AnswerValue? _v0 = widget.value;
  late final _text = TextEditingController(text: switch (_v0) { TextValue(:final text) => text, _ => '' });
  late final _number = TextEditingController(
      text: switch (_v0) {
    NumberValue(:final value) => _fmtNumber(value),
    _ => '',
  });
  late final _unit = TextEditingController(text: switch (_v0) { NumberValue(:final unit) => unit, _ => '' });
  // alan başına ayrı: hızlı alan değişiminde önceki bekleyen kayıt kaybolmasın
  final _debText = Debounce(), _debNumber = Debounce();
  bool numberError = false;

  static String _fmtNumber(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    for (final d in [_debText, _debNumber]) {
      d.flush();
    }
    for (final c in [_text, _number, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(AnswerValue? v) => widget.onChanged(v);

  void _saveNumber() {
    final raw = _number.text.replaceAll(' ', '').replaceAll(',', '.');
    if (raw.isEmpty) {
      setState(() => numberError = false);
      _set(null);
      return;
    }
    final n = double.tryParse(raw);
    setState(() => numberError = n == null);
    if (n != null) _set(NumberValue(n, widget.fixedUnit ?? _unit.text.trim()));
  }

  Future<DateTime?> _pickDate(DateTime? initial) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
  }

  ChoiceChip _choice(String key, String label, bool selected, VoidCallback onTap) => ChoiceChip(
        key: ValueKey(key),
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: kBlue,
        labelStyle: TextStyle(color: selected ? Colors.white : kText),
        onSelected: (_) => onTap(),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final value = widget.value;
    final k = widget.keyPrefix;
    switch (widget.type) {
      case AnswerType.yesNo:
        final cur = value is YesNoValue ? value.value : null;
        return Wrap(spacing: 8, children: [
          for (final (y, name, label) in [
            (YesNo.yes, 'yes', l.answerYes),
            (YesNo.no, 'no', l.answerNo),
            (YesNo.notApplicable, 'na', l.answerNa),
          ])
            _choice('$k-$name', label, cur == y, () => _set(cur == y ? null : YesNoValue(y))),
        ]);
      case AnswerType.shortText:
      case AnswerType.longText:
        final long = widget.type == AnswerType.longText;
        return TextField(
          key: ValueKey('$k-text'),
          controller: _text,
          minLines: long ? 3 : 1,
          maxLines: long ? 8 : 1,
          decoration: InputDecoration(hintText: l.answerTextHint),
          onChanged: (s) => _debText(() => _set(s.trim().isEmpty ? null : TextValue(s))),
        );
      case AnswerType.number:
        final fixed = widget.fixedUnit;
        final number = TextField(
          key: ValueKey('$k-number'),
          controller: _number,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: l.typeNumber,
            errorText: numberError ? l.answerNumberInvalid : null,
            suffixText: fixed == null || fixed.isEmpty ? null : fixed,
          ),
          onChanged: (_) => _debNumber(_saveNumber),
        );
        if (fixed != null) return number;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: number),
          const SizedBox(width: 8),
          SizedBox(
            width: 130,
            child: TextField(
              key: ValueKey('$k-unit'),
              controller: _unit,
              decoration: InputDecoration(
                hintText: l.answerUnit,
                suffixIcon: PopupMenuButton<String>(
                  key: ValueKey('$k-unit-menu'),
                  icon: const Icon(LucideIcons.chevronDown, size: 18, color: kGrey),
                  onSelected: (u) {
                    _unit.text = u;
                    _saveNumber();
                  },
                  itemBuilder: (_) => [for (final u in kNumberUnits) PopupMenuItem(value: u, child: Text(u))],
                ),
              ),
              onChanged: (_) => _debNumber(_saveNumber),
            ),
          ),
        ]);
      case AnswerType.singleChoice:
        final cur = value is ChoiceValue ? value.optionId : null;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in widget.options)
            _choice('$k-opt-${o.id}', o.label, cur == o.id, () => _set(cur == o.id ? null : ChoiceValue(o.id))),
        ]);
      case AnswerType.multiChoice:
        final cur = value is MultiChoiceValue ? value.optionIds : const <String>[];
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in widget.options)
            FilterChip(
              key: ValueKey('$k-opt-${o.id}'),
              label: Text(o.label),
              selected: cur.contains(o.id),
              selectedColor: kBlue.withValues(alpha: 0.15),
              onSelected: (on) {
                // seçenek sırasını koru
                final next = [
                  for (final x in widget.options)
                    if (x.id == o.id ? on : cur.contains(x.id)) x.id,
                ];
                _set(next.isEmpty ? null : MultiChoiceValue(next));
              },
            ),
        ]);
      case AnswerType.date:
        final cur = value is DateValue ? value.date : null;
        return Row(children: [
          OutlinedButton.icon(
            key: ValueKey('$k-date'),
            onPressed: () async {
              final d = await _pickDate(cur);
              if (d != null) _set(DateValue(d));
            },
            icon: const Icon(LucideIcons.calendar),
            label: Text(cur == null ? l.answerPickDate : formatDate(cur)),
          ),
          if (cur != null)
            IconButton(
              key: ValueKey('$k-date-clear'),
              icon: const Icon(LucideIcons.x, color: kGrey),
              onPressed: () => _set(null),
            ),
        ]);
    }
  }
}
