import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import 'line_screen.dart' show supplierMatches;
import 'supplier_editor_screen.dart';

/// Merkezi üpjünçiler sanawy: gözleg, goşmak, işjeň / arhiw.
class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  bool archived = false;
  String query = '';

  void _open([String? id]) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SupplierEditorScreen(supplierId: id)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final proc = context.watch<AppController>().procurement;
    final q = query.trim().toLowerCase();
    final list = [
      for (final s in archived ? proc.archivedSuppliers : proc.suppliers)
        if (q.isEmpty || supplierMatches(s.details, q)) s,
    ];
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.suppliers)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        FilledButton.icon(
          key: const ValueKey('sup-add'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _open,
          icon: const Icon(LucideIcons.plus),
          label: Text(l.supAdd),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('sup-search'),
          decoration: InputDecoration(prefixIcon: const Icon(LucideIcons.search), hintText: l.supSearchHint),
          onChanged: (v) => setState(() => query = v),
        ),
        const SizedBox(height: 8),
        Row(spacing: 8, children: [
          ChoiceChip(
            key: const ValueKey('sup-filter-active'),
            label: Text(l.procActive),
            selected: !archived,
            onSelected: (_) => setState(() => archived = false),
          ),
          ChoiceChip(
            key: const ValueKey('sup-filter-archived'),
            label: Text(l.qaArchive),
            selected: archived,
            onSelected: (_) => setState(() => archived = true),
          ),
        ]),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            child: Column(children: [
              const Icon(LucideIcons.users, size: 48, color: kGrey),
              const SizedBox(height: 12),
              Text(archived ? l.supArchivedEmpty : l.supEmpty,
                  textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
            ]),
          ),
        for (final s in list)
          Card(
            key: ValueKey('sup-${s.id}'),
            margin: const EdgeInsets.only(top: 8),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: kIconBg, borderRadius: BorderRadius.circular(kButtonRadius)),
                child: const Icon(LucideIcons.building, color: kBlue),
              ),
              title: Text(s.details.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              subtitle: Builder(builder: (_) {
                final d = s.details;
                final where = [d.city, d.country].where((x) => x.isNotEmpty).join(', ');
                final parts = [d.nameZh, where, d.contactPerson].where((x) => x.isNotEmpty);
                return parts.isEmpty ? const SizedBox.shrink() : Text(parts.join(' · '), maxLines: 2);
              }),
              trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
              onTap: () => _open(s.id),
            ),
          ),
      ]),
    );
  }
}
