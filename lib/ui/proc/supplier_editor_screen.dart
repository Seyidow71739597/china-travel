import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/procurement.dart';
import '../../state/app_controller.dart';
import '../../state/procurement_controller.dart';
import '../qa/qa_widgets.dart';
import '../files/media_widgets.dart';
import '../theme.dart';

/// Üpjünçi goşmak / üýtgetmek. Täze üpjünçi ýatda saklananda onuň id-si bilen ýapylýar.
/// Bar bolan üpjünçide: gatnaşýan liniýalary, arhiw we pozmak (liniýada bolsa pozulmaýar).
class SupplierEditorScreen extends StatefulWidget {
  const SupplierEditorScreen({super.key, this.supplierId});
  final String? supplierId;

  @override
  State<SupplierEditorScreen> createState() => _SupplierEditorScreenState();
}

class _SupplierEditorScreenState extends State<SupplierEditorScreen> {
  late final _app = context.read<AppController>();
  late final _proc = _app.procurement;
  late final _s = widget.supplierId == null ? null : _proc.supplierById(widget.supplierId!);
  late final SupplierDetails _d = _s?.details ?? const SupplierDetails();
  late final _c = <String, TextEditingController>{
    'name': TextEditingController(text: _d.name),
    'name-zh': TextEditingController(text: _d.nameZh),
    'name-en': TextEditingController(text: _d.nameEn),
    'address': TextEditingController(text: _d.address),
    'address-zh': TextEditingController(text: _d.addressZh),
    'address-en': TextEditingController(text: _d.addressEn),
    'country': TextEditingController(text: _d.country),
    'city': TextEditingController(text: _d.city),
    'website': TextEditingController(text: _d.website),
    'email': TextEditingController(text: _d.email),
    'phone': TextEditingController(text: _d.phone),
    'contact': TextEditingController(text: _d.contactPerson),
    'position': TextEditingController(text: _d.contactPosition),
    'notes': TextEditingController(text: _d.notes),
  };
  late String? placeId = _d.placeId;
  bool nameError = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  SupplierDetails get _details => SupplierDetails(
        name: _c['name']!.text,
        nameZh: _c['name-zh']!.text,
        nameEn: _c['name-en']!.text,
        address: _c['address']!.text,
        addressZh: _c['address-zh']!.text,
        addressEn: _c['address-en']!.text,
        country: _c['country']!.text,
        city: _c['city']!.text,
        website: _c['website']!.text,
        email: _c['email']!.text,
        phone: _c['phone']!.text,
        contactPerson: _c['contact']!.text,
        contactPosition: _c['position']!.text,
        notes: _c['notes']!.text,
        placeId: placeId,
      );

  Future<void> _save() async {
    if (_c['name']!.text.trim().isEmpty) {
      setState(() => nameError = true);
      return;
    }
    final s = _s;
    if (s == null) {
      final created = await _proc.createSupplier(_details);
      if (mounted) Navigator.pop(context, created?.id);
    } else {
      await _proc.updateSupplier(s.id, _details);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _delete(Supplier s) async {
    final l = AppLocalizations.of(context)!;
    if (_proc.supplierUsage(s.id).isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l.supInUse),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close))],
        ),
      );
      return;
    }
    if (!await confirmQaDelete(context, l.supDeleteConfirm(s.details.name))) return;
    await _proc.deleteSupplier(s.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _setArchived(Supplier s, bool archived) async {
    await _proc.setSupplierArchived(s.id, archived);
    if (mounted) Navigator.pop(context);
  }

  Widget _field(String key, String label, {int maxLines = 1, TextInputType? type}) => TextField(
        key: ValueKey('se-$key'),
        controller: _c[key],
        minLines: maxLines > 1 ? 2 : 1,
        maxLines: maxLines,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          errorText: key == 'name' && nameError ? label : null,
        ),
        onChanged: key == 'name'
            ? (_) {
                if (nameError) setState(() => nameError = false);
              }
            : null,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final s = _s;
    final places = context.watch<AppController>().places;
    final usage = s == null ? const <SupplierUse>[] : context.watch<AppController>().procurement.supplierUsage(s.id);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(s == null ? l.supNew : l.supEdit)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('se-save'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: Text(l.save),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          _field('name', l.coName),
          _field('name-zh', l.supNameZh),
          _field('name-en', l.supNameEn),
          _field('address', l.address, maxLines: 3),
          _field('address-zh', l.supAddressZh, maxLines: 3),
          _field('address-en', l.supAddressEn, maxLines: 3),
          Row(spacing: 12, children: [
            Expanded(child: _field('country', l.supCountry)),
            Expanded(child: _field('city', l.supCity)),
          ]),
          _field('website', l.website, type: TextInputType.url),
          _field('email', l.coEmail, type: TextInputType.emailAddress),
          _field('phone', l.phone, type: TextInputType.phone),
          _field('contact', l.supContact),
          _field('position', l.supPosition),
          _field('notes', l.note, maxLines: 6),
          DropdownButtonFormField<String?>(
            key: const ValueKey('se-place'),
            initialValue: places.any((p) => p.id == placeId) ? placeId : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.supPlace),
            items: [
              DropdownMenuItem(value: null, child: Text(l.supNoPlace)),
              for (final p in places)
                DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => placeId = v),
          ),
          if (s != null) ...[
            const SizedBox(height: 4),
            Text(l.supUsage, style: text.titleSmall),
            if (usage.isEmpty) Text(l.supNotUsed, style: text.bodyMedium?.copyWith(color: kGrey)),
            for (final u in usage) Text('${u.project.name} — ${u.line.name}', style: text.bodyMedium),
            ProcMediaCard(ownerId: s.id, keyPrefix: 'supplier-media'),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              key: ValueKey(s.archived ? 'se-restore' : 'se-archive'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => _setArchived(s, !s.archived),
              icon: Icon(s.archived ? LucideIcons.archiveRestore : LucideIcons.archive),
              label: Text(s.archived ? l.qaRestore : l.procArchive),
            ),
            TextButton.icon(
              key: const ValueKey('se-delete'),
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
              onPressed: () => _delete(s),
              icon: const Icon(LucideIcons.trash2),
              label: Text(l.supDelete),
            ),
          ],
        ]),
      ),
    );
  }
}
