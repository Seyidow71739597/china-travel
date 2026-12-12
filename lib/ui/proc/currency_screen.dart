import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';

/// Taslamanyň deňeşdirme pul birligi we elde girizilen kurslar (1 X = … esasy birlik).
class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key, required this.projectId});
  final String projectId;

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  late final _proc = context.read<AppController>().procurement;
  late final _p = _proc.projectById(widget.projectId);
  late final _main = TextEditingController(text: _p?.compareCurrency);
  final _other = TextEditingController();
  late final _rates = <String, TextEditingController>{
    for (final c in {..._proc.projectCurrencies(widget.projectId), ...?_p?.rates.keys}.toList()..sort())
      c: TextEditingController(text: _p?.rates[c] == null ? '' : _rateText(_p!.rates[c]!)),
  };
  final bad = <String>{};

  static String _rateText(double v) => v.toString().replaceAll('.', ',');

  @override
  void dispose() {
    for (final c in [_main, _other, ..._rates.values]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _cur => _main.text.trim().toUpperCase();

  void _addOther() {
    final c = _other.text.trim().toUpperCase();
    if (c.isEmpty || _rates.containsKey(c)) return;
    setState(() {
      _rates[c] = TextEditingController();
      _other.clear();
    });
  }

  Future<void> _save() async {
    final parsed = {
      for (final e in _rates.entries)
        if (e.key != _cur) e.key: parseAmount(e.value.text)
    };
    setState(() {
      bad
        ..clear()
        ..addAll([
          for (final e in parsed.entries)
            if (e.value != null && (e.value!.isNaN || e.value! <= 0)) e.key
        ]);
    });
    if (bad.isNotEmpty) return;
    await _proc.setProjectCurrency(widget.projectId, _cur, {
      for (final e in parsed.entries)
        if (e.value != null) e.key: e.value!
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locked = _proc.isProjectLocked(widget.projectId);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.curTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Text(l.curHint, style: text.bodySmall?.copyWith(color: kGrey)),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('cur-main'),
          controller: _main,
          readOnly: locked,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: l.curMain),
        ),
        for (final e in _rates.entries)
          if (e.key != _cur)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextField(
                key: ValueKey('cur-rate-${e.key}'),
                controller: e.value,
                readOnly: locked || _cur.isEmpty,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixText: '${l.curRate(e.key)} ',
                  suffixText: _cur,
                  errorText: bad.contains(e.key) ? l.curRate(e.key) : null,
                ),
              ),
            ),
        if (!locked) ...[
          const SizedBox(height: 12),
          Row(spacing: 8, children: [
            Expanded(
              child: TextField(
                key: const ValueKey('cur-other'),
                controller: _other,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: l.curOther),
              ),
            ),
            TextButton.icon(
              key: const ValueKey('cur-add'),
              onPressed: _addOther,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l.curAdd),
            ),
          ]),
          const SizedBox(height: 20),
          FilledButton(
            key: const ValueKey('cur-save'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: Text(l.save),
          ),
        ],
      ]),
    );
  }
}
