import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/library.dart';
import '../../state/app_controller.dart';
import '../category_tile.dart';
import '../files/doc_badge.dart';
import '../files/document_viewer.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';
import 'doc_cover.dart';

/// Belge ayrıntısı: bilgiler, bağlı yerler ve işlemler.
class DocDetailScreen extends StatelessWidget {
  const DocDetailScreen({super.key, required this.docId});

  final String docId;

  Future<void> _delete(BuildContext context, AppController c, LibraryDoc d) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l.deleteDocConfirm(d.title)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          TextButton(
            key: const ValueKey('confirm-delete-doc'),
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    Navigator.of(context).pop();
    await c.library.deleteDoc(d.id);
  }

  Future<void> _link(BuildContext context, AppController c, LibraryDoc d) async {
    final l = AppLocalizations.of(context)!;
    final linked = c.library.locationsOf(d.id).toSet();
    final choices = c.places.where((p) => !linked.contains(p.id)).toList();
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
          child: ListView(shrinkWrap: true, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(l.linkToPlace, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            if (choices.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Text(l.noPlacesToLink, style: const TextStyle(color: kGrey)),
              ),
            for (final p in choices)
              ListTile(
                key: ValueKey('link-place-${p.id}'),
                leading: CategoryTile(category: p.category, size: 40, image: c.placeIcon(p.id)),
                title: Text(p.name.isEmpty ? l.newPlace : p.name),
                subtitle: Text(categoryLabel(l, p.category)),
                onTap: () => Navigator.pop(ctx, p.id),
              ),
          ]),
        ),
      ),
    );
    if (id != null) await c.library.link(d.id, id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final d = c.library.byId(docId);
    if (d == null) return const Scaffold(); // silindi
    final text = Theme.of(context).textTheme;
    final cat = c.library.categoryById(d.categoryId) ?? kBuiltInCategories.last;
    final places = [
      for (final id in c.library.locationsOf(d.id))
        if (c.placeById(id) case final p?) p,
    ];

    Widget info(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 130, child: Text(label, style: text.bodyMedium?.copyWith(color: kGrey))),
            Expanded(child: Text(value, style: text.bodyMedium)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(d.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const ValueKey('doc-fav'),
            tooltip: d.favorite ? l.removeFavorite : l.addFavorite,
            icon: Icon(LucideIcons.star, color: d.favorite ? const Color(0xFFF59E0B) : kGrey),
            onPressed: () => c.library.toggleFavorite(d.id),
          ),
          IconButton(
            key: const ValueKey('doc-edit'),
            tooltip: l.editInfo,
            icon: const Icon(LucideIcons.pencil),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => ChangeNotifierProvider.value(value: c, child: _EditDoc(doc: d)),
            ),
          ),
        ],
      ),
      body: ListView(key: const ValueKey('doc-detail-list'), padding: const EdgeInsets.all(16), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 96,
            height: 124,
            child: ClipRRect(borderRadius: BorderRadius.circular(kButtonRadius), child: DocCover(doc: d)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.title, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(docCategoryLabel(l, cat), style: text.bodyMedium?.copyWith(color: kBlue)),
              if (d.lastOpenedAt != null)
                Text(l.lastOpenedOn(formatDate(d.lastOpenedAt!)), style: text.bodySmall?.copyWith(color: kGrey)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('doc-open'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => openDocument(context, d),
          icon: const Icon(LucideIcons.bookOpen),
          // kaldığı yer varsa düğme onu söyler (açılınca oradan başlar)
          label: Text(switch ((resumesPosition(d), d.lastPosition)) {
            (true, final int p) when p > 0 =>
              d.kind == DocKind.powerpoint ? l.continueSlide(p + 1) : l.continuePage(p + 1),
            _ => l.openDocument,
          }),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('doc-download'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final ok = await c.downloadDocument(d);
            if (ok == false) return;
            messenger.showSnackBar(SnackBar(content: Text(ok == null ? l.docDownloadFailed : l.formWordSaved)));
          },
          icon: const Icon(LucideIcons.download),
          label: Text(l.docDownload),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(children: [
              info(l.fieldFormat, docKindLabel(d.kind)),
              info(l.fieldFileName, d.originalFileName),
              info(l.fieldSize, formatSize(d.size)),
              info(l.fieldAdded, formatDate(d.createdAt)),
              if (d.tags.isNotEmpty) info(l.tags, d.tags.join(', ')),
            ]),
          ),
        ),
        if (d.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.fieldDescription, style: text.labelLarge?.copyWith(color: kGrey)),
                const SizedBox(height: 6),
                Text(d.description, style: text.bodyMedium),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.linkedPlaces, style: text.labelLarge?.copyWith(color: kGrey)),
              if (places.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(l.noLinkedPlaces, style: text.bodyMedium),
                ),
              for (final p in places)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CategoryTile(category: p.category, size: 36, image: c.placeIcon(p.id)),
                  title: Text(p.name.isEmpty ? l.newPlace : p.name),
                  trailing: IconButton(
                    key: ValueKey('unlink-place-${p.id}'),
                    tooltip: l.unlinkFile,
                    icon: const Icon(LucideIcons.unlink, color: kGrey, size: 20),
                    onPressed: () => c.library.unlink(d.id, p.id),
                  ),
                ),
              TextButton.icon(
                key: const ValueKey('doc-link'),
                onPressed: () => _link(context, c, d),
                icon: const Icon(LucideIcons.link),
                label: Text(l.linkToPlace),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          key: const ValueKey('doc-delete'),
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
          onPressed: () => _delete(context, c, d),
          icon: const Icon(LucideIcons.trash2),
          label: Text(l.deleteDocument),
        ),
      ]),
    );
  }
}

/// Başlık, açıklama, kategori ve etiketleri düzenler (asıl dosya değişmez).
class _EditDoc extends StatefulWidget {
  const _EditDoc({required this.doc});
  final LibraryDoc doc;

  @override
  State<_EditDoc> createState() => _EditDocState();
}

class _EditDocState extends State<_EditDoc> {
  late final _title = TextEditingController(text: widget.doc.title);
  late final _desc = TextEditingController(text: widget.doc.description);
  late final _tags = TextEditingController(text: widget.doc.tags.join(', '));
  late String _category = widget.doc.categoryId;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    await context.read<AppController>().library.updateDoc(
          widget.doc.id,
          title: title.isEmpty ? widget.doc.title : title,
          description: _desc.text.trim(),
          categoryId: _category,
          tags: [
            for (final t in _tags.text.split(','))
              if (t.trim().isNotEmpty) t.trim(),
          ],
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final lib = context.watch<AppController>().library;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              DocBadge(kind: widget.doc.kind, size: 32),
              const SizedBox(width: 12),
              Expanded(child: Text(l.editInfo, style: Theme.of(context).textTheme.titleMedium)),
            ]),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('edit-title'),
              controller: _title,
              decoration: InputDecoration(labelText: l.fieldTitle),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('edit-desc'),
              controller: _desc,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: l.fieldDescription),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('edit-category'),
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.fieldCategory),
              items: [
                for (final c in lib.categories)
                  DropdownMenuItem(value: c.id, child: Text(docCategoryLabel(l, c), overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('edit-tags'),
              controller: _tags,
              decoration: InputDecoration(labelText: l.fieldTags),
            ),
            const SizedBox(height: 16),
            FilledButton(key: const ValueKey('edit-save'), onPressed: _save, child: Text(l.save)),
          ]),
        ),
      ),
    );
  }
}
