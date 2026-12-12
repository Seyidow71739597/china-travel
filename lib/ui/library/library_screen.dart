import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/library.dart';
import '../../services/library_search.dart';
import '../../state/app_controller.dart';
import '../files/doc_badge.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';
import 'category_manager_screen.dart';
import 'doc_cover.dart';
import 'doc_detail_screen.dart';

/// Kitaphana: arama, ekle, tür ve kategori süzgeçleri, bölümler, ızgara/sanaw.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();
  DocKind? kind;
  String? categoryId;
  bool favorites = false;
  bool recent = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(LibraryDoc d) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocDetailScreen(docId: d.id)));

  Widget _chip(Key key, String label, bool selected, VoidCallback onTap, {Widget? avatar}) => ChoiceChip(
        key: key,
        avatar: avatar,
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: kBlue,
        labelStyle: TextStyle(color: selected ? Colors.white : kText),
        onSelected: (_) => onTap(),
      );

  /// Bütün belgeler ya da sonuçlar: ızgara (kapaklı kartlar) veya sanaw.
  Widget _docSliver(List<LibraryDoc> docs, bool grid, String Function(String) catName) {
    final text = Theme.of(context).textTheme;
    if (!grid) {
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i];
            return Card(
              key: ValueKey('doc-row-${d.id}'),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _open(d),
                leading: DocBadge(kind: d.kind),
                title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${catName(d.categoryId)} · ${formatSize(d.size)} · ${formatDate(d.createdAt)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: d.favorite ? const Icon(LucideIcons.star, size: 18, color: Color(0xFFF59E0B)) : null,
              ),
            );
          },
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        itemCount: docs.length,
        itemBuilder: (_, i) {
          final d = docs[i];
          return Card(
            key: ValueKey('doc-card-${d.id}'),
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _open(d),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: DocCover(doc: d)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text(d.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                      if (d.favorite) const Icon(LucideIcons.star, size: 14, color: Color(0xFFF59E0B)),
                    ]),
                    Text('${docKindLabel(d.kind)} · ${formatSize(d.size)}',
                        style: text.bodySmall?.copyWith(color: kGrey)),
                  ]),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final lib = c.library;
    final text = Theme.of(context).textTheme;
    String catName(String id) => docCategoryLabel(l, lib.categoryById(id) ?? kBuiltInCategories.last);
    final query = DocQuery(
        text: _search.text, kind: kind, categoryId: categoryId, favorites: favorites, recent: recent, sort: lib.sort);
    final results = searchDocs(lib.docs, lib.links, query,
        categoryName: catName, locationName: (id) => c.placeById(id)?.name);

    Widget header(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        );

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TextField(
          key: const ValueKey('lib-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(LucideIcons.search, color: kGrey),
            hintText: l.librarySearchHint,
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(LucideIcons.x, color: kGrey),
                    onPressed: () => setState(_search.clear),
                  ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: FilledButton.icon(
          key: const ValueKey('lib-add'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => lib.importDocs(),
          icon: const Icon(LucideIcons.filePlus),
          label: Text(l.addDocument),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(spacing: 8, children: [
          for (final k in DocKind.values)
            _chip(ValueKey('kind-${k.name}'), docKindLabel(k), kind == k,
                () => setState(() => kind = kind == k ? null : k),
                avatar: Icon(docKindIcon(k), size: 16, color: kind == k ? Colors.white : docKindColor(k))),
          _chip(const ValueKey('filter-fav'), l.favorites, favorites, () => setState(() => favorites = !favorites),
              avatar: Icon(LucideIcons.star, size: 16, color: favorites ? Colors.white : const Color(0xFFF59E0B))),
          _chip(const ValueKey('filter-recent'), l.filterRecent, recent, () => setState(() => recent = !recent),
              avatar: Icon(LucideIcons.clock, size: 16, color: recent ? Colors.white : kGrey)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
        child: Row(children: [
          Expanded(child: Text(l.contentCategories, style: text.titleSmall?.copyWith(color: kGrey))),
          IconButton(
            key: const ValueKey('manage-categories'),
            tooltip: l.manageCategories,
            icon: const Icon(LucideIcons.settings2, color: kGrey, size: 20),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const CategoryManagerScreen())),
          ),
        ]),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(spacing: 8, children: [
          for (final cat in lib.categories)
            _chip(ValueKey('cat-${cat.id}'), docCategoryLabel(l, cat), categoryId == cat.id,
                () => setState(() => categoryId = categoryId == cat.id ? null : cat.id)),
        ]),
      ),
    ];
    // belge listesi ayrı sliver: yüzlerce belgede yalnız görünenler kurulur
    Widget? docs;

    if (lib.docs.isEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
        child: Column(children: [
          const Icon(LucideIcons.libraryBig, size: 48, color: kGrey),
          const SizedBox(height: 12),
          Text(l.libraryEmpty, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
        ]),
      ));
    } else if (query.isFiltering) {
      children.add(const SizedBox(height: 16));
      if (results.isEmpty) {
        children.add(Padding(
          padding: const EdgeInsets.all(32),
          child: Text(l.notFound, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
        ));
      } else {
        docs = _docSliver(results, lib.gridView, catName);
      }
    } else {
      final byAdded = [...lib.docs]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final opened = lib.docs.where((d) => d.lastOpenedAt != null).toList()
        ..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));
      final favs = lib.docs.where((d) => d.favorite).toList();
      children
        ..add(header(l.recentlyAdded))
        ..add(_Shelf(prefix: 'recent', docs: byAdded.take(10).toList(), onOpen: _open));
      if (opened.isNotEmpty) {
        children
          ..add(header(l.recentlyOpened))
          ..add(_Shelf(
              prefix: 'opened',
              docs: opened.take(10).toList(),
              onOpen: _open,
              caption: (d) => l.lastOpenedOn(formatDate(d.lastOpenedAt!))));
      }
      if (favs.isNotEmpty) {
        children
          ..add(header(l.favorites))
          ..add(_Shelf(prefix: 'fav', docs: favs, onOpen: _open));
      }
      children.add(header(l.allDocuments));
      docs = _docSliver(results, lib.gridView, catName);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.library),
        actions: [
          if (lib.docs.isNotEmpty)
            IconButton(
              key: const ValueKey('lib-download-all'),
              tooltip: l.docDownloadAll,
              icon: const Icon(LucideIcons.download),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final ok = await context.read<AppController>().downloadLibraryZip();
                if (ok == false) return;
                messenger.showSnackBar(SnackBar(content: Text(ok == null ? l.docDownloadFailed : l.formWordSaved)));
              },
            ),
          IconButton(
            key: const ValueKey('view-toggle'),
            tooltip: lib.gridView ? l.listView : l.gridView,
            icon: Icon(lib.gridView ? LucideIcons.list : LucideIcons.layoutGrid),
            onPressed: () => lib.setGridView(!lib.gridView),
          ),
          PopupMenuButton<DocSort>(
            key: const ValueKey('sort-menu'),
            tooltip: l.sortBy,
            icon: const Icon(LucideIcons.arrowUpDown),
            initialValue: lib.sort,
            onSelected: lib.setSort,
            itemBuilder: (_) => [
              for (final s in DocSort.values) PopupMenuItem(value: s, child: Text(docSortLabel(l, s))),
            ],
          ),
        ],
      ),
      body: CustomScrollView(key: const ValueKey('lib-list'), slivers: [
        SliverList.list(children: children),
        if (docs != null) docs,
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ]),
    );
  }
}

/// Bölüm rafı: yatay kaydırılan küçük kapaklar.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.prefix, required this.docs, required this.onOpen, this.caption});

  final String prefix;
  final List<LibraryDoc> docs;
  final ValueChanged<LibraryDoc> onOpen;
  final String Function(LibraryDoc)? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: docs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final d = docs[i];
          return SizedBox(
            width: 112,
            child: InkWell(
              key: ValueKey('$prefix-${d.id}'),
              borderRadius: BorderRadius.circular(kCardRadius),
              onTap: () => onOpen(d),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 140,
                  width: 112,
                  child: ClipRRect(borderRadius: BorderRadius.circular(kButtonRadius), child: DocCover(doc: d)),
                ),
                const SizedBox(height: 6),
                Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
                Text(caption?.call(d) ?? docKindLabel(d.kind),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: kGrey)),
              ]),
            ),
          );
        },
      ),
    );
  }
}
