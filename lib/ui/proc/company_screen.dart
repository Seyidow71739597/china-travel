import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../confirm_remove.dart';
import '../panels/photo_view.dart';
import '../theme.dart';

/// Kompaniýa maglumatlary (hasabatlar üçin): ady, logo, salgy, telefon, e-poçta, saýt, düşündiriş.
class CompanyScreen extends StatefulWidget {
  const CompanyScreen({super.key});

  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends State<CompanyScreen> {
  late final _proc = context.read<AppController>().procurement;
  late final _co = _proc.company;
  late final _name = TextEditingController(text: _co.name);
  late final _address = TextEditingController(text: _co.address);
  late final _phone = TextEditingController(text: _co.phone);
  late final _email = TextEditingController(text: _co.email);
  late final _website = TextEditingController(text: _co.website);
  late final _desc = TextEditingController(text: _co.description);

  @override
  void dispose() {
    for (final c in [_name, _address, _phone, _email, _website, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    // logo ayrıca kaydedilir; güncel profil üzerine yalnız metin alanları yazılır
    await _proc.updateCompany(_proc.company.copyWith(
      name: _name.text.trim(),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      website: _website.text.trim(),
      description: _desc.text.trim(),
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final logo = context.watch<AppController>().procurement.company.logoPath;
    Widget field(String key, TextEditingController c, String label,
            {TextInputType? type, int lines = 1, IconData? icon}) =>
        TextField(
          key: ValueKey(key),
          controller: c,
          keyboardType: type,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 6,
          decoration: InputDecoration(labelText: label, prefixIcon: icon == null ? null : Icon(icon, size: 20)),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.procCompany)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('co-save'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _save,
            child: Text(l.save),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          Text(l.coHint, style: const TextStyle(color: kGrey)),
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(kButtonRadius),
              child: Container(
                width: 72,
                height: 72,
                color: kIconBg,
                child: logo == null
                    ? const Icon(LucideIcons.building2, color: kGrey, size: 32)
                    : photoImage(logo, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextButton.icon(
                  key: const ValueKey('co-logo-pick'),
                  onPressed: _proc.pickLogo,
                  icon: const Icon(LucideIcons.imagePlus, size: 18),
                  label: Text(l.coLogoPick),
                ),
                if (logo != null)
                  TextButton.icon(
                    key: const ValueKey('co-logo-remove'),
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
                    onPressed: () async {
                      if (await confirmRemove(context, name: l.coLogoRemove)) await _proc.removeLogo();
                    },
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: Text(l.coLogoRemove),
                  ),
              ]),
            ),
          ]),
          field('co-name', _name, l.coName, icon: LucideIcons.building2),
          field('co-address', _address, l.address, lines: 2, icon: LucideIcons.mapPin),
          field('co-phone', _phone, l.phone, type: TextInputType.phone, icon: LucideIcons.phone),
          field('co-email', _email, l.coEmail, type: TextInputType.emailAddress, icon: LucideIcons.mail),
          field('co-website', _website, l.website, type: TextInputType.url, icon: LucideIcons.globe),
          field('co-desc', _desc, l.procDescription, lines: 3),
        ]),
      ),
    );
  }
}
