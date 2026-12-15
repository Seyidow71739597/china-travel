import '../models/library.dart';

enum DocSort { name, added, opened, size, category }

/// Kitaphana araması ve süzgeçleri (hepsi birlikte uygulanır).
class DocQuery {
  const DocQuery({
    this.text = '',
    this.kind,
    this.categoryId,
    this.favorites = false,
    this.recent = false,
    this.sort = DocSort.added,
  });

  final String text;
  final DocKind? kind;
  final String? categoryId;
  final bool favorites;

  /// Son 7 günde eklenenler.
  final bool recent;
  final DocSort sort;

  bool get isFiltering => text.trim().isNotEmpty || kind != null || categoryId != null || favorites || recent;
}

const _recentDays = 7;

/// Türkmen harflerini (ve Rusça «ё»yi) sadeleştirir: arama ve sıralama «Ş» ile «S»yi aynı sayar.
String fold(String s) {
  const map = {'ç': 'c', 'ä': 'a', 'ö': 'o', 'ü': 'u', 'ş': 's', 'ž': 'z', 'ň': 'n', 'ý': 'y', 'ı': 'i', 'ё': 'е'};
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final ch in lower.split('')) {
    b.write(map[ch] ?? ch);
  }
  return b.toString();
}

/// İnternetsiz arama: başlık, dosya adı, açıklama, etiketler, kategori adı, bağlı yer adları.
List<LibraryDoc> searchDocs(
  List<LibraryDoc> docs,
  List<DocLink> links,
  DocQuery q, {
  required String Function(String categoryId) categoryName,
  required String? Function(String locationId) locationName,
  DateTime? now,
}) {
  final needle = fold(q.text.trim());
  final since = (now ?? DateTime.now()).subtract(const Duration(days: _recentDays));
  bool matches(LibraryDoc d) {
    if (q.kind != null && d.kind != q.kind) return false;
    if (q.categoryId != null && d.categoryId != q.categoryId) return false;
    if (q.favorites && !d.favorite) return false;
    if (q.recent && d.createdAt.isBefore(since)) return false;
    if (needle.isEmpty) return true;
    final places = [
      for (final l in links)
        if (l.documentId == d.id) locationName(l.locationId) ?? '',
    ];
    final hay = [d.title, d.originalFileName, d.description, ...d.tags, categoryName(d.categoryId), ...places];
    return hay.any((h) => fold(h).contains(needle));
  }

  final out = docs.where(matches).toList();
  int byName(LibraryDoc a, LibraryDoc b) => fold(a.title).compareTo(fold(b.title));
  out.sort(switch (q.sort) {
    DocSort.name => byName,
    DocSort.added => (a, b) => b.createdAt.compareTo(a.createdAt),
    DocSort.opened => (a, b) {
        final x = a.lastOpenedAt, y = b.lastOpenedAt;
        if (x == null && y == null) return byName(a, b);
        if (x == null) return 1;
        if (y == null) return -1;
        return y.compareTo(x);
      },
    DocSort.size => (a, b) => b.size.compareTo(a.size),
    DocSort.category => (a, b) {
        final c = fold(categoryName(a.categoryId)).compareTo(fold(categoryName(b.categoryId)));
        return c != 0 ? c : byName(a, b);
      },
  });
  return out;
}
