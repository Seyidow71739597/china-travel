import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../services/nav_links.dart';
import '../../services/photo_service.dart';
import '../../state/app_controller.dart';
import '../files/attachment_tile.dart';
import '../files/doc_badge.dart';
import '../files/file_format.dart';
import '../category_tile.dart';
import '../labels.dart';
import '../qa/location_qa_screen.dart';
import '../theme.dart';
import 'category_picker.dart';
import 'hold_to_delete.dart';
import 'mini_map.dart';
import 'photo_view.dart';
import 'show_address_screen.dart';

Future<void> showPlaceDetail(BuildContext context, String id) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PlaceDetail(id: id),
    );

/// Görseldeki «Booking Detail» kartı gibi: ad, adres, kategori, süre, not.
class _PlaceDetail extends StatefulWidget {
  const _PlaceDetail({required this.id});
  final String id;

  @override
  State<_PlaceDetail> createState() => _PlaceDetailState();
}

class _PlaceDetailState extends State<_PlaceDetail> {
  late final TextEditingController _name;
  late final TextEditingController _note;
  late final TextEditingController _website;
  late final TextEditingController _phone;
  late final TextEditingController _nameEn;
  late final TextEditingController _nameZh;
  late final TextEditingController _addressEn;
  late final TextEditingController _addressZh;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppController>().placeById(widget.id);
    _name = TextEditingController(text: p?.name ?? '');
    _note = TextEditingController(text: p?.note ?? '');
    _website = TextEditingController(text: p?.website ?? '');
    _phone = TextEditingController(text: p?.phone ?? '');
    _nameEn = TextEditingController(text: p?.nameEn ?? '');
    _nameZh = TextEditingController(text: p?.nameZh ?? '');
    _addressEn = TextEditingController(text: p?.addressEn ?? '');
    _addressZh = TextEditingController(text: p?.addressZh ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _website.dispose();
    _phone.dispose();
    _nameEn.dispose();
    _nameZh.dispose();
    _addressEn.dispose();
    _addressZh.dispose();
    super.dispose();
  }

  /// Dokunma anındaki güncel değerden hesaplar (art arda dokunuşlar kaybolmasın).
  void _changeVisit(AppController c, int delta) {
    final cur = c.placeById(widget.id);
    if (cur == null) return;
    c.updatePlace(cur.copyWith(visitMinutes: (cur.visitMinutes + delta).clamp(15, 480)));
  }

  Widget _field(String key, TextEditingController ctrl, String label, ValueChanged<String> onChanged) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextField(
          key: ValueKey(key),
          controller: ctrl,
          decoration: InputDecoration(labelText: label),
          onChanged: onChanged,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final p = c.placeById(widget.id);
    if (p == null) return const SizedBox(height: 120);
    final text = Theme.of(context).textTheme;
    Widget section(String title) => Text(title.toUpperCase(), style: text.labelMedium?.copyWith(color: kGrey));

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // 1–2. Ad ve renkli kategori
                Row(children: [
                  CategoryTile(category: p.category, size: 56, image: c.placeIcon(p.id)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      style: text.titleLarge,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (v) => c.updatePlace(p.copyWith(name: v)),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                // 3. Haritada konumu
                MiniMap(key: const ValueKey('mini-map'), place: p),
                const SizedBox(height: 12),
                // 4. Adres ve koordinatlar
                if (p.address.isNotEmpty) Text(p.address, style: text.bodyMedium),
                Text(coordsText(p), style: text.bodySmall?.copyWith(color: kGrey)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('show-address'),
                  onPressed: () => showAddress(context, p),
                  icon: const Icon(LucideIcons.languages),
                  label: Text(l.showAddress),
                ),
                const SizedBox(height: 12),
                // 5. Site ve telefon
                TextField(
                  key: const ValueKey('website-detail'),
                  controller: _website,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(LucideIcons.globe, color: kGrey),
                    labelText: l.website,
                    hintText: l.websiteHint,
                    suffixIcon: websiteUri(p.website) == null
                        ? null
                        : IconButton(
                            key: const ValueKey('open-website'),
                            tooltip: l.openWebsite,
                            icon: const Icon(LucideIcons.externalLink, color: kBlue),
                            onPressed: () => c.openUrl(websiteUri(p.website).toString()),
                          ),
                  ),
                  onChanged: (v) => c.updatePlace(p.copyWith(website: v.trim())),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('phone-detail'),
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(LucideIcons.phone, color: kGrey),
                    labelText: l.phone,
                    suffixIcon: p.phone.trim().isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey('call-phone'),
                            icon: const Icon(LucideIcons.phoneCall, color: kBlue),
                            onPressed: () => c.openUrl('tel:${p.phone.replaceAll(' ', '')}'),
                          ),
                  ),
                  onChanged: (v) => c.updatePlace(p.copyWith(phone: v.trim())),
                ),
                const Divider(height: 28),
                section(l.category),
                const SizedBox(height: 8),
                CategoryPicker(selected: p.category, onChanged: (cat) => c.updatePlace(p.copyWith(category: cat))),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(l.visitDuration, style: text.bodyMedium)),
                  IconButton(
                    key: const ValueKey('visit-minus'),
                    icon: const Icon(LucideIcons.circleMinus),
                    onPressed: p.visitMinutes <= 15 ? null : () => _changeVisit(c, -15),
                  ),
                  Text(formatDuration(l, p.visitMinutes * 60), style: text.titleSmall),
                  IconButton(
                    key: const ValueKey('visit-plus'),
                    icon: const Icon(LucideIcons.circlePlus),
                    onPressed: p.visitMinutes >= 480 ? null : () => _changeVisit(c, 15),
                  ),
                ]),
                // 6. Notlar
                TextField(
                  controller: _note,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: l.note),
                  onChanged: (v) => c.updatePlace(p.copyWith(note: v)),
                ),
                // 7. Fotoğraflar
                const Divider(height: 28),
                section(l.photos),
                const SizedBox(height: 8),
                if (p.photos.isNotEmpty)
                  SizedBox(
                    height: 80,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: p.photos.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => GestureDetector(
                        key: ValueKey('photo-$i'),
                        onTap: () => showPhoto(context, p.id, p.photos[i]),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(kButtonRadius),
                          child: SizedBox(width: 80, height: 80, child: photoImage(p.photos[i], fit: BoxFit.cover)),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('photo-camera'),
                      onPressed: () => c.addPhoto(p.id, PhotoSource.camera),
                      icon: const Icon(LucideIcons.camera),
                      label: Text(l.takePhoto),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('photo-gallery'),
                      onPressed: () => c.addPhoto(p.id, PhotoSource.gallery),
                      icon: const Icon(LucideIcons.images),
                      label: Text(l.fromGallery),
                    ),
                  ),
                ]),
                // 8. Belgeler
                const Divider(height: 28),
                section(l.documents),
                const SizedBox(height: 4),
                for (final d in c.library.docsFor(p.id))
                  DocTile(
                    doc: d,
                    subtitle: '${formatSize(d.size)} · ${formatDate(d.createdAt)}',
                    // yer ekranında belge silinmez; yalnız bağlantı kalkar
                    trailing: IconButton(
                      key: ValueKey('unlink-file-${d.id}'),
                      tooltip: l.unlinkFile,
                      icon: const Icon(LucideIcons.unlink, color: kGrey, size: 20),
                      onPressed: () => c.library.unlink(d.id, p.id),
                    ),
                  ),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                    key: const ValueKey('add-file'),
                    onPressed: () => c.library.importDocs(linkTo: p.id),
                    icon: const Icon(LucideIcons.filePlus),
                    label: Text(l.addFile),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('add-from-library'),
                    onPressed: () => _pickFromLibrary(context, c, p.id),
                    icon: const Icon(LucideIcons.libraryBig),
                    label: Text(l.addFromLibrary),
                  ),
                ]),
              ]),
            ),
          ),
          // Bu yerin soruları ve duşuşyklar (ayrı ekran)
          Card(
            child: ListTile(
              key: const ValueKey('place-qa'),
              leading: const Icon(LucideIcons.clipboardList, color: kBlue),
              title: Text(l.qaTab),
              subtitle: Text(l.placeQaSummary(c.qa.questionsFor(p.id).length, c.qa.visitsFor(p.id).length)),
              trailing: const Icon(LucideIcons.chevronRight, color: kGrey),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => LocationQaScreen(placeId: p.id))),
            ),
          ),
          const SizedBox(height: 12),
          // 9. Git
          FilledButton.icon(
            onPressed: () => c.openNavigation(p),
            icon: const Icon(LucideIcons.navigation),
            label: Text(l.go),
          ),
          const SizedBox(height: 8),
          // 10. Baryldy
          Card(
            child: SwitchListTile(
              key: const ValueKey('visited-switch'),
              title: Text(l.visited),
              value: p.visited,
              onChanged: (_) => c.toggleVisited(p.id),
            ),
          ),
          // İsteğe bağlı EN/ZH ad ve adresler
          Card(
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: const ValueKey('names-section'),
                leading: const Icon(LucideIcons.languages, color: kGrey),
                title: Text(l.namesAndAddresses),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  _field('name-en', _nameEn, l.nameEn, (v) => c.updatePlace(p.copyWith(nameEn: v.trim()))),
                  _field('name-zh', _nameZh, l.nameZh, (v) => c.updatePlace(p.copyWith(nameZh: v.trim()))),
                  _field('address-en', _addressEn, l.addressEn,
                      (v) => c.updatePlace(p.copyWith(addressEn: v.trim()))),
                  _field('address-zh', _addressZh, l.addressZh,
                      (v) => c.updatePlace(p.copyWith(addressZh: v.trim()))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          HoldToDelete(
            label: l.delete,
            doneLabel: l.deletedDone,
            onDeleted: () {
              Navigator.pop(context);
              c.removePlace(p.id);
            },
          ),
          const SizedBox(height: 6),
          Text(l.holdToDelete, textAlign: TextAlign.center, style: text.bodySmall?.copyWith(color: kGrey)),
        ]),
      ),
    );
  }
}

/// Kütüphanede olup bu yere henüz bağlanmamış belgelerden birini seçtirir ve bağlar.
Future<void> _pickFromLibrary(BuildContext context, AppController c, String placeId) async {
  final l = AppLocalizations.of(context)!;
  final linked = {for (final d in c.library.docsFor(placeId)) d.id};
  final choices = c.library.docs.where((d) => !linked.contains(d.id)).toList()
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  final id = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(l.addFromLibrary, style: Theme.of(ctx).textTheme.titleMedium),
          ),
          if (choices.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Text(l.filesEmpty, style: const TextStyle(color: kGrey)),
            ),
          for (final d in choices)
            ListTile(
              key: ValueKey('lib-pick-${d.id}'),
              leading: DocBadge(kind: d.kind),
              title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${formatSize(d.size)} · ${formatDate(d.createdAt)}'),
              onTap: () => Navigator.pop(ctx, d.id),
            ),
        ]),
      ),
    ),
  );
  if (id != null) await c.library.link(id, placeId);
}
