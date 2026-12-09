import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../services/nav_links.dart';
import '../../services/photo_service.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../theme.dart';
import 'category_picker.dart';
import 'hold_to_delete.dart';
import 'photo_view.dart';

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

  @override
  void initState() {
    super.initState();
    final p = context.read<AppController>().placeById(widget.id);
    _name = TextEditingController(text: p?.name ?? '');
    _note = TextEditingController(text: p?.note ?? '');
    _website = TextEditingController(text: p?.website ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _website.dispose();
    super.dispose();
  }

  /// Dokunma anındaki güncel değerden hesaplar (art arda dokunuşlar kaybolmasın).
  void _changeVisit(AppController c, int delta) {
    final cur = c.placeById(widget.id);
    if (cur == null) return;
    c.updatePlace(cur.copyWith(visitMinutes: (cur.visitMinutes + delta).clamp(15, 480)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final p = c.placeById(widget.id);
    if (p == null) return const SizedBox(height: 120);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: kIconBg, borderRadius: BorderRadius.circular(kButtonRadius)),
                    child: Icon(categoryIcon(p.category), size: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      TextField(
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
                      if (p.address.isNotEmpty)
                        Text(p.address, style: text.bodyMedium?.copyWith(color: kGrey)),
                      Text('${p.lat.toStringAsFixed(5)}, ${p.lng.toStringAsFixed(5)}',
                          style: text.bodySmall?.copyWith(color: kGrey)),
                    ]),
                  ),
                ]),
                const Divider(height: 28),
                Text(l.category.toUpperCase(), style: text.labelMedium?.copyWith(color: kGrey)),
                const SizedBox(height: 8),
                CategoryPicker(selected: p.category, onChanged: (cat) => c.updatePlace(p.copyWith(category: cat))),
                const Divider(height: 28),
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
                const SizedBox(height: 8),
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
                SwitchListTile(
                  key: const ValueKey('visited-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.visited),
                  value: p.visited,
                  onChanged: (_) => c.toggleVisited(p.id),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _note,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: l.note),
                  onChanged: (v) => c.updatePlace(p.copyWith(note: v)),
                ),
                const Divider(height: 28),
                Text(l.photos.toUpperCase(), style: text.labelMedium?.copyWith(color: kGrey)),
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
              ]),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => c.openNavigation(p),
            icon: const Icon(LucideIcons.navigation),
            label: Text(l.go),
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
