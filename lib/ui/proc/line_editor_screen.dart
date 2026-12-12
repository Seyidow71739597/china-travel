import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../labels.dart';

/// Liniýa goşmak / üýtgetmek: ad (zorunlu), düşündiriş, tehniki talaplar, kuwwat, býujet we pul birligi.
class LineEditorScreen extends StatefulWidget {
  const LineEditorScreen({super.key, this.projectId, this.lineId}) : assert((projectId == null) != (lineId == null));

  /// Täze liniýa üçin.
  final String? projectId;

  /// Bar bolan liniýa üçin.
  final String? lineId;

  @override
  State<LineEditorScreen> createState() => _LineEditorScreenState();
}

class _LineEditorScreenState extends State<LineEditorScreen> {
  late final _proc = context.read<AppController>().procurement;
  late final _l = widget.lineId == null ? null : _proc.lineById(widget.lineId!);
  late final _name = TextEditingController(text: _l?.name);
  late final _desc = TextEditingController(text: _l?.description);
  late final _req = TextEditingController(text: _l?.requirements);
  late final _capacity = TextEditingController(text: _l?.capacity);
  late final _budget = TextEditingController(text: _l?.budget == null ? '' : formatAmount(_l!.budget!));
  late final _currency = TextEditingController(text: _l?.currency);
  bool nameError = false;
  bool budgetError = false;

  @override
  void dispose() {
    for (final c in [_name, _desc, _req, _capacity, _budget, _currency]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final budget = parseAmount(_budget.text);
    setState(() {
      nameError = _name.text.trim().isEmpty;
      budgetError = budget != null && budget.isNaN;
    });
    if (nameError || budgetError) return;
    final l = _l;
    if (l == null) {
      await _proc.createLine(
        projectId: widget.projectId!,
        name: _name.text,
        description: _desc.text,
        requirements: _req.text,
        capacity: _capacity.text,
        budget: budget,
        currency: _currency.text,
      );
    } else {
      await _proc.updateLine(l.id,
          name: _name.text,
          description: _desc.text,
          requirements: _req.text,
          capacity: _capacity.text,
          budget: () => budget,
          currency: _currency.text);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(_l == null ? l.procNewLine : l.procEditLine)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('le-save'),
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
            key: const ValueKey('le-name'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l.lineName, errorText: nameError ? l.lineName : null),
            onChanged: (_) {
              if (nameError) setState(() => nameError = false);
            },
          ),
          TextField(
            key: const ValueKey('le-desc'),
            controller: _desc,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(labelText: l.procDescription),
          ),
          TextField(
            key: const ValueKey('le-req'),
            controller: _req,
            minLines: 2,
            maxLines: 8,
            decoration: InputDecoration(labelText: l.lineRequirements),
          ),
          TextField(
            key: const ValueKey('le-capacity'),
            controller: _capacity,
            decoration: InputDecoration(labelText: l.lineCapacity),
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            Expanded(
              flex: 2,
              child: TextField(
                key: const ValueKey('le-budget'),
                controller: _budget,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l.lineBudget, errorText: budgetError ? l.lineBudget : null),
                onChanged: (_) {
                  if (budgetError) setState(() => budgetError = false);
                },
              ),
            ),
            Expanded(
              child: TextField(
                key: const ValueKey('le-currency'),
                controller: _currency,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: l.lineCurrency, hintText: 'USD'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
