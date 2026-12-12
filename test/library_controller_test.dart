import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/attachment.dart';
import 'package:travel_planner/models/library.dart';
import 'package:travel_planner/services/file_service.dart';
import 'package:travel_planner/services/library_search.dart';
import 'package:travel_planner/services/storage.dart';
import 'package:travel_planner/services/thumbnailer.dart';
import 'package:travel_planner/state/library_controller.dart';

class FakeFiles implements FileService {
  List<PickedDoc> next = const [PickedDoc(name: 'Price.pdf', ext: 'pdf', size: 2048, path: '/files/1.pdf')];
  final deleted = <String>[];
  @override
  Future<List<PickedDoc>> pick() async => next;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class FakeThumbs implements Thumbnailer {
  final made = <String>[];
  bool fail = false;
  @override
  Future<String?> create(LibraryDoc d) async {
    made.add(d.id);
    return fail ? null : '/thumbs/${d.id}.png';
  }
}

Future<LibraryController> lib(FakeFiles f) async {
  final c = LibraryController(storage: Storage(), files: f);
  await c.load();
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  group('arama', searchTests);

  test('yer olmadan belge eklenir (birden çok), başlık uzantısız, kalıcı', () async {
    final f = FakeFiles()
      ..next = const [
        PickedDoc(name: 'Price.pdf', ext: 'pdf', size: 2048, path: '/files/1.pdf'),
        PickedDoc(name: 'Deck.pptx', ext: 'pptx', size: 10, path: '/files/2.pptx'),
      ];
    final c = await lib(f);
    final added = await c.importDocs();
    expect(added, hasLength(2));
    expect(c.docs.map((d) => d.title).toSet(), {'Price', 'Deck'});
    expect(c.links, isEmpty);
    expect(c.docs.every((d) => d.categoryId == kOtherCategory), isTrue);
    final again = await lib(FakeFiles());
    expect(again.docs.map((d) => d.originalFileName).toSet(), {'Price.pdf', 'Deck.pptx'});
  });

  test('içe aktarırken yere bağlanabilir; vazgeçilirse bir şey olmaz', () async {
    final f = FakeFiles();
    final c = await lib(f);
    await c.importDocs(linkTo: 'P1');
    expect(c.docsFor('P1').single.title, 'Price');
    f.next = const [];
    expect(await c.importDocs(), isEmpty);
    expect(c.docs, hasLength(1));
  });

  test('bir belge birden çok yere bağlanır (dosya kopyalanmaz); bağlantı kaldırmak belgeyi silmez', () async {
    final f = FakeFiles();
    final c = await lib(f);
    final d = (await c.importDocs()).single;
    await c.link(d.id, 'A');
    await c.link(d.id, 'B');
    await c.link(d.id, 'B'); // ikinci kez eklenmez
    expect(c.locationsOf(d.id), ['A', 'B']);
    expect(c.docsFor('A').single.path, c.docsFor('B').single.path);
    expect(c.docs, hasLength(1));
    await c.unlink(d.id, 'A');
    expect(c.locationsOf(d.id), ['B']);
    expect(c.docs, hasLength(1));
    expect(f.deleted, isEmpty);
  });

  test('belge silinince kaydı, bağlantıları, dosyası ve kapağı gider', () async {
    final f = FakeFiles();
    final c = await lib(f);
    final d = (await c.importDocs(linkTo: 'A')).single;
    await c.setThumb(d.id, '/thumbs/x.png');
    await c.deleteDoc(d.id);
    expect(c.docs, isEmpty);
    expect(c.links, isEmpty);
    expect(f.deleted, containsAll(['/files/1.pdf', '/thumbs/x.png']));
  });

  test('bilgiler düzenlenir; favori açılıp kapanır; updatedAt ilerler', () async {
    final c = await lib(FakeFiles());
    final d = (await c.importDocs()).single;
    await c.updateDoc(d.id,
        title: 'ABC katalog', description: 'Fabrika görüşmesi', categoryId: 'catalog', tags: ['abc']);
    await c.toggleFavorite(d.id);
    final e = c.byId(d.id)!;
    expect([e.title, e.description, e.categoryId, e.tags, e.favorite],
        ['ABC katalog', 'Fabrika görüşmesi', 'catalog', ['abc'], true]);
    expect(e.originalFileName, 'Price.pdf'); // asıl dosya adı değişmez
    expect(e.updatedAt.isBefore(d.createdAt), isFalse);
    await c.toggleFavorite(d.id);
    expect(c.byId(d.id)!.favorite, isFalse);
  });

  test('özel kategori eklenir, adı değişir, silinince belgeleri Başga’ya geçer', () async {
    final c = await lib(FakeFiles());
    final d = (await c.importDocs()).single;
    final id = await c.addCategory('Nusgalar');
    expect(c.categories.last.id, id);
    expect(c.categories.first.id, 'company');
    await c.updateDoc(d.id, categoryId: id);
    await c.renameCategory(id, 'Täze');
    expect(c.categoryById(id)!.nameTk, 'Täze');
    final again = await lib(FakeFiles());
    expect(again.categoryById(id)!.nameRu, 'Täze');
    await c.deleteCategory(id);
    expect(c.categoryById(id), isNull);
    expect(c.byId(d.id)!.categoryId, kOtherCategory);
    expect(c.docs, hasLength(1));
    await c.deleteCategory('catalog'); // hazır kategori silinmez
    expect(c.categoryById('catalog'), isNotNull);
  });

  test('açılış kaydı: son açılma ve sayfa saklanır', () async {
    final c = await lib(FakeFiles());
    final d = (await c.importDocs()).single;
    await c.markOpened(d.id);
    expect(c.byId(d.id)!.lastOpenedAt, isNotNull);
    await c.savePosition(d.id, 7);
    final again = await lib(FakeFiles());
    expect(again.byId(d.id)!.lastPosition, 7);
  });

  test('olmayan yerlere bağlantılar budanır, belgeler kalır', () async {
    final c = await lib(FakeFiles());
    final d = (await c.importDocs()).single;
    await c.link(d.id, 'A');
    await c.link(d.id, 'B');
    await c.pruneLocations({'B'});
    expect(c.locationsOf(d.id), ['B']);
    await c.pruneLocations({});
    expect(c.links, isEmpty);
    expect(c.docs, hasLength(1));
  });

  test('eski Faýllar belgeleri bir kez taşınır; bağlantılar korunur, yeri olmayan da kalır', () async {
    final old = [
      Attachment(id: 'a1', placeId: 'P1', name: 'A.pdf', ext: 'pdf', size: 1, addedAt: DateTime(2026), path: '/f/a'),
      Attachment(id: 'a2', placeId: 'P1', name: 'B.xlsx', ext: 'xlsx', size: 1, addedAt: DateTime(2026), path: '/f/b'),
    ];
    SharedPreferences.setMockInitialValues(
        {'attachments_v1': jsonEncode(old.map((a) => a.toJson()).toList())});
    final c = await lib(FakeFiles());
    expect(c.docs.map((d) => d.id).toSet(), {'a1', 'a2'});
    expect(c.docsFor('P1'), hasLength(2));
    await c.deleteDoc('a1');
    final again = await lib(FakeFiles()); // ikinci kez taşınmaz
    expect(again.docs.map((d) => d.id), ['a2']);
  });

  test('bozuk kayıt: boş kütüphane, çökme yok', () async {
    SharedPreferences.setMockInitialValues({'library_v1': '{bozuk'});
    final c = await lib(FakeFiles());
    expect(c.docs, isEmpty);
    expect(c.categories, hasLength(kBuiltInCategories.length));
  });

  test('performans: 500 belge kaydedilip 1 sn içinde yüklenir', () async {
    final f = FakeFiles()
      ..next = [
        for (var i = 0; i < 500; i++) PickedDoc(name: 'Doc $i.pdf', ext: 'pdf', size: i, path: '/files/$i.pdf'),
      ];
    final c2 = LibraryController(storage: Storage(), files: f);
    await c2.load();
    await c2.importDocs();
    for (var i = 0; i < 500; i += 2) {
      await c2.link(c2.docs[i].id, 'P${i % 7}');
    }
    final sw = Stopwatch()..start();
    final again = await lib(FakeFiles());
    sw.stop();
    expect(again.docs, hasLength(500));
    expect(again.links, hasLength(250));
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });

  test('kapak: PDF, PPTX, DOCX için üretilir (Excel ikon kalır); başarısız olan bir daha denenmez', () async {
    final f = FakeFiles()
      ..next = const [
        PickedDoc(name: 'A.pdf', ext: 'pdf', size: 1, path: '/f/a'),
        PickedDoc(name: 'B.xlsx', ext: 'xlsx', size: 1, path: '/f/b'),
        PickedDoc(name: 'C.pptx', ext: 'pptx', size: 1, path: '/f/c'),
        PickedDoc(name: 'D.docx', ext: 'docx', size: 1, path: '/f/d'),
      ];
    final thumbs = FakeThumbs();
    final c = LibraryController(storage: Storage(), files: f, thumbs: thumbs);
    await c.load();
    await c.importDocs();
    await c.thumbnailsDone;
    String? t(String title) => c.docs.firstWhere((d) => d.title == title).thumbPath;
    expect(t('A'), '/thumbs/${c.docs.firstWhere((d) => d.title == 'A').id}.png');
    expect(t('C'), isNotNull);
    expect(t('D'), isNotNull);
    expect(t('B'), isNull);
    expect(thumbs.made, hasLength(3));

    thumbs.fail = true;
    f.next = const [PickedDoc(name: 'E.pdf', ext: 'pdf', size: 1, path: '/f/e')];
    await c.importDocs();
    await c.thumbnailsDone;
    expect(t('E'), ''); // denendi, yok
    final again = LibraryController(storage: Storage(), files: f, thumbs: thumbs);
    await again.load();
    await again.thumbnailsDone;
    expect(thumbs.made, hasLength(4)); // açılışta yeniden denenmedi
  });

  test('kapak: taşınan eski belgelerin kapağı açılışta üretilir', () async {
    final old = [
      Attachment(id: 'a1', placeId: 'P1', name: 'A.pdf', ext: 'pdf', size: 1, addedAt: DateTime(2026), path: '/f/a'),
    ];
    SharedPreferences.setMockInitialValues({'attachments_v1': jsonEncode(old.map((a) => a.toJson()).toList())});
    final thumbs = FakeThumbs();
    final c = LibraryController(storage: Storage(), files: FakeFiles(), thumbs: thumbs);
    await c.load();
    await c.thumbnailsDone;
    expect(c.byId('a1')!.thumbPath, '/thumbs/a1.png');
  });

  test('boş kapak yolu silinirken dosya silinmeye çalışılmaz', () async {
    final f = FakeFiles();
    final c = await lib(f);
    final d = (await c.importDocs()).single;
    await c.setThumb(d.id, '');
    await c.deleteDoc(d.id);
    expect(f.deleted, ['/files/1.pdf']);
  });

  test('depolama: sayı, toplam boyut, türlere göre; bulunamayan dosyalar sayılır, silinmez', () async {
    final f = FakeFiles()
      ..next = const [
        PickedDoc(name: 'A.pdf', ext: 'pdf', size: 1000, path: '/yok/a.pdf'),
        PickedDoc(name: 'B.pdf', ext: 'pdf', size: 500, path: '/yok/b.pdf'),
        PickedDoc(name: 'C.xlsx', ext: 'xlsx', size: 24, path: '/yok/c.xlsx'),
      ];
    final c = await lib(f);
    await c.importDocs();
    final st = c.stats;
    expect(st.count, 3);
    expect(st.bytes, 1524);
    expect(st.byKind[DocKind.pdf], 2);
    expect(st.byKind[DocKind.excel], 1);
    expect(st.byKind[DocKind.word], 0);
    expect(await c.missingFiles(), hasLength(3));
    expect(c.docs, hasLength(3));
    expect(f.deleted, isEmpty);
  });
}





LibraryDoc mk(String id, String title,
        {String ext = 'pdf',
        int size = 1,
        String cat = kOtherCategory,
        String desc = '',
        List<String> tags = const [],
        bool fav = false,
        DateTime? created,
        DateTime? opened}) =>
    LibraryDoc(
        id: id,
        title: title,
        originalFileName: '$title.$ext',
        path: '/f/$id',
        ext: ext,
        size: size,
        createdAt: created ?? DateTime(2026, 1, 1),
        categoryId: cat,
        description: desc,
        tags: tags,
        favorite: fav,
        lastOpenedAt: opened);

void searchTests() {
  final docs = [
    mk('1', 'Katalog', ext: 'pdf', size: 30, cat: 'catalog', desc: 'ABC firmasynyň 2026 katalogy',
        created: DateTime(2026, 12, 9), opened: DateTime(2026, 12, 10)),
    mk('2', 'Contract', ext: 'docx', size: 10, cat: 'contracts', tags: ['xyz'], fav: true,
        created: DateTime(2026, 11, 1)),
    mk('3', 'Price list', ext: 'xlsx', size: 20, cat: 'prices', created: DateTime(2026, 12, 1),
        opened: DateTime(2026, 12, 11)),
  ];
  final links = [DocLink(id: 'l', documentId: '3', locationId: 'P', createdAt: DateTime(2026))];
  String catName(String id) => {'catalog': 'Önüm kataloglary', 'contracts': 'Şertnamalar'}[id] ?? id;
  String? place(String id) => id == 'P' ? 'ABC Factory' : null;
  List<String> ids(List<LibraryDoc> l) => [for (final d in l) d.id];
  List<String> q(DocQuery query) =>
      ids(searchDocs(docs, links, query, categoryName: catName, locationName: place, now: DateTime(2026, 12, 11)));

  test('arama: başlık, dosya adı, açıklama, etiket, kategori adı, yer adı; büyük-küçük harf fark etmez', () {
    expect(q(const DocQuery(text: 'katal')), ['1']);
    expect(q(const DocQuery(text: 'contract.docx')), ['2']);
    expect(q(const DocQuery(text: 'abc firmasy')), ['1']);
    expect(q(const DocQuery(text: 'XYZ')), ['2']);
    expect(q(const DocQuery(text: 'şertnama')), ['2']);
    expect(q(const DocQuery(text: 'factory')), ['3']);
    expect(q(const DocQuery(text: 'yok')), isEmpty);
  });

  test('süzgeçler birlikte: tür, kategori, halanlar, son 7 gün', () {
    expect(q(const DocQuery(kind: DocKind.excel)), ['3']);
    expect(q(const DocQuery(categoryId: 'contracts')), ['2']);
    expect(q(const DocQuery(favorites: true)), ['2']);
    expect(q(const DocQuery(recent: true)), unorderedEquals(['1']));
    expect(q(const DocQuery(kind: DocKind.pdf, favorites: true)), isEmpty);
  });

  test('sıralama: ad, eklenme (yeni önce), son açılan, boyut (büyük önce), kategori', () {
    expect(q(const DocQuery(sort: DocSort.name)), ['2', '1', '3']);
    expect(q(const DocQuery(sort: DocSort.added)), ['1', '3', '2']);
    expect(q(const DocQuery(sort: DocSort.opened)), ['3', '1', '2']);
    expect(q(const DocQuery(sort: DocSort.size)), ['1', '3', '2']);
    expect(q(const DocQuery(sort: DocSort.category)), ['1', '3', '2']); // Önüm.., prices, Şertnamalar
  });
}
