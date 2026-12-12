import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/library.dart';
import '../services/file_service.dart';
import '../services/library_search.dart';
import '../services/storage.dart';
import '../services/thumbnailer.dart';

/// Kitaphana: belgeler, kategoriler ve yer bağlantıları.
/// Yerleri bilmez; bağlantılar yalnızca yer kimliği tutar (harita modülüne bağımlı değil).
class LibraryController extends ChangeNotifier {
  LibraryController({required Storage storage, required FileService files, Thumbnailer? thumbs})
      : _storage = storage,
        _files = files,
        _thumbs = thumbs;

  static const _uuid = Uuid();
  final Storage _storage;
  final FileService _files;
  final Thumbnailer? _thumbs;

  /// Kapak üretimi arka planda, sırayla; testler bekleyebilsin diye.
  Future<void> thumbnailsDone = Future.value();

  List<LibraryDoc> docs = [];
  List<DocLink> links = [];
  List<DocCategory> _custom = [];

  /// Kitaphana görünümü (kalıcı): ızgara mı sanaw mı, hangi sıra.
  bool gridView = true;
  DocSort sort = DocSort.added;

  /// Hazır kategoriler (Başga en sonda) ve ardından özel olanlar.
  List<DocCategory> get categories => [...kBuiltInCategories, ..._custom];

  /// Ayarlar'daki depolama bilgisi.
  LibraryStats get stats => LibraryStats(
        count: docs.length,
        bytes: docs.fold(0, (sum, d) => sum + d.size),
        byKind: {for (final k in DocKind.values) k: docs.where((d) => d.kind == k).length},
      );

  /// Dosyası bulunamayan belgeler (kayıt silinmez; kullanıcı karar verir).
  Future<List<String>> missingFiles() async => [
        for (final d in docs)
          if (!await fileExists(d.path)) d.id,
      ];

  LibraryDoc? byId(String id) {
    for (final d in docs) {
      if (d.id == id) return d;
    }
    return null;
  }

  DocCategory? categoryById(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<LibraryDoc> docsFor(String locationId) {
    final ids = {for (final l in links) if (l.locationId == locationId) l.documentId};
    return docs.where((d) => ids.contains(d.id)).toList();
  }

  List<String> locationsOf(String docId) =>
      [for (final l in links) if (l.documentId == docId) l.locationId];

  Future<void> load() async {
    final data = await _storage.loadLibrary();
    if (data == null) {
      await _migrate();
    } else {
      docs = [...data.docs];
      links = [...data.links];
      _custom = [...data.categories];
    }
    gridView = await _storage.loadSetting('library_view') != 'list';
    final sortName = await _storage.loadSetting('library_sort');
    sort = DocSort.values.firstWhere((s) => s.name == sortName, orElse: () => DocSort.added);
    notifyListeners();
    _queueThumbs(docs); // taşınan ya da yarıda kalanlar
  }

  /// Eski Faýllar belgelerini bir kez taşır (dosyalar yerinde kalır).
  Future<void> _migrate() async {
    final old = await _storage.loadAttachments();
    docs = [];
    links = [];
    for (final a in old) {
      final (d, l) = migrateAttachment(a, linkId: _uuid.v4());
      docs.add(d);
      links.add(l);
    }
    await _save();
  }

  Future<void> _save() =>
      _storage.saveLibrary(LibraryData(docs: docs, categories: _custom, links: links));

  Future<void> _changed() async {
    await _save();
    notifyListeners();
  }

  Future<void> setGridView(bool grid) async {
    gridView = grid;
    notifyListeners();
    await _storage.saveSetting('library_view', grid ? 'grid' : 'list');
  }

  Future<void> setSort(DocSort s) async {
    sort = s;
    notifyListeners();
    await _storage.saveSetting('library_sort', s.name);
  }

  /// Dosya seçtirir, kopyalar ve ekler; [linkTo] verilirse o yere bağlar.
  Future<List<LibraryDoc>> importDocs({String? linkTo}) async {
    final picked = await _files.pick();
    if (picked.isEmpty) return const [];
    final now = DateTime.now();
    final added = [
      for (final p in picked)
        LibraryDoc(
          id: _uuid.v4(),
          title: p.name.contains('.') ? p.name.substring(0, p.name.lastIndexOf('.')) : p.name,
          originalFileName: p.name,
          path: p.path,
          ext: p.ext,
          size: p.size,
          createdAt: now,
        ),
    ];
    docs = [...docs, ...added];
    if (linkTo != null) {
      links = [
        ...links,
        for (final d in added) DocLink(id: _uuid.v4(), documentId: d.id, locationId: linkTo, createdAt: now),
      ];
    }
    await _changed();
    _queueThumbs(added);
    return added;
  }

  /// Uygulamanın ürettiği dosyayı (zaten uygulama klasöründe) ekler.
  Future<LibraryDoc> addGenerated({required String fileName, required String path, required int size}) async {
    final dot = fileName.lastIndexOf('.');
    final doc = LibraryDoc(
      id: _uuid.v4(),
      title: dot > 0 ? fileName.substring(0, dot) : fileName,
      originalFileName: fileName,
      path: path,
      ext: dot > 0 ? fileName.substring(dot + 1).toLowerCase() : '',
      size: size,
      createdAt: DateTime.now(),
    );
    docs = [...docs, doc];
    await _changed();
    _queueThumbs([doc]);
    return doc;
  }

  Future<void> _replace(String id, LibraryDoc Function(LibraryDoc) f) async {
    docs = [for (final d in docs) d.id == id ? f(d) : d];
    await _changed();
  }

  Future<void> updateDoc(String id,
          {String? title, String? description, String? categoryId, List<String>? tags}) =>
      _replace(
          id,
          (d) => d.copyWith(
              title: title,
              description: description,
              categoryId: categoryId,
              tags: tags,
              updatedAt: DateTime.now()));

  Future<void> toggleFavorite(String id) => _replace(id, (d) => d.copyWith(favorite: !d.favorite));

  Future<void> markOpened(String id) => _replace(id, (d) => d.copyWith(lastOpenedAt: DateTime.now()));

  /// Okumaya devam: son sayfa/slayt.
  Future<void> savePosition(String id, int position) =>
      _replace(id, (d) => d.copyWith(lastPosition: position));

  /// Kapağı olmayanlar için sırayla üretir; başarısız olan '' olarak işaretlenir (yeniden denenmez).
  void _queueThumbs(List<LibraryDoc> list) {
    final t = _thumbs;
    if (t == null) return;
    final todo = list.where((d) => d.thumbPath == null && kThumbKinds.contains(d.kind)).map((d) => d.id).toList();
    if (todo.isEmpty) return;
    thumbnailsDone = thumbnailsDone.then((_) async {
      for (final id in todo) {
        final d = byId(id);
        if (d == null) continue; // bu arada silindi
        final path = await t.create(d);
        if (byId(id) == null) {
          if (path != null) await _files.delete(path);
          continue;
        }
        await setThumb(id, path ?? '');
      }
    });
  }

  Future<void> setThumb(String id, String path) => _replace(id, (d) => d.copyWith(thumbPath: path));

  /// Kaydı, bağlantılarını, dosyasını ve kapağını kalıcı olarak siler.
  Future<void> deleteDoc(String id) async {
    final d = byId(id);
    if (d == null) return;
    docs = docs.where((x) => x.id != id).toList();
    links = links.where((l) => l.documentId != id).toList();
    await _changed();
    await _files.delete(d.path);
    final thumb = d.thumbPath;
    if (thumb != null && thumb.isNotEmpty) await _files.delete(thumb);
  }

  Future<void> link(String docId, String locationId) async {
    if (byId(docId) == null || locationsOf(docId).contains(locationId)) return;
    links = [...links, DocLink(id: _uuid.v4(), documentId: docId, locationId: locationId, createdAt: DateTime.now())];
    await _changed();
  }

  /// Yalnızca bağlantıyı kaldırır; belge kütüphanede kalır.
  Future<void> unlink(String docId, String locationId) async {
    links = links.where((l) => !(l.documentId == docId && l.locationId == locationId)).toList();
    await _changed();
  }

  /// Artık olmayan yerlere bağlantıları kaldırır (belgeler kalır).
  Future<void> pruneLocations(Set<String> existing) async {
    final kept = links.where((l) => existing.contains(l.locationId)).toList();
    if (kept.length == links.length) return;
    links = kept;
    await _changed();
  }

  Future<String> addCategory(String name) async {
    final c = DocCategory(id: _uuid.v4(), nameTk: name, nameRu: name, isCustom: true, createdAt: DateTime.now());
    _custom = [..._custom, c];
    await _changed();
    return c.id;
  }

  Future<void> renameCategory(String id, String name) async {
    _custom = [
      for (final c in _custom)
        c.id == id ? DocCategory(id: c.id, nameTk: name, nameRu: name, isCustom: true, createdAt: c.createdAt) : c,
    ];
    await _changed();
  }

  /// Yalnızca özel kategori silinir; belgeleri Başga'ya geçer.
  Future<void> deleteCategory(String id) async {
    if (!_custom.any((c) => c.id == id)) return;
    _custom = _custom.where((c) => c.id != id).toList();
    docs = [for (final d in docs) d.categoryId == id ? d.copyWith(categoryId: kOtherCategory) : d];
    await _changed();
  }
}

class LibraryStats {
  const LibraryStats({required this.count, required this.bytes, required this.byKind});
  final int count;
  final int bytes;
  final Map<DocKind, int> byKind;
}
