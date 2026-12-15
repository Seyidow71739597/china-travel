import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/services/file_service.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/files/document_viewer.dart';
import 'package:travel_planner/ui/library/doc_detail_screen.dart';

class FakeLocation implements LocationService {
  @override
  Future<LatLng?> current() async => null;
}

class FakeFiles implements FileService {
  List<PickedDoc> next = const [PickedDoc(name: 'Price.pdf', ext: 'pdf', size: 2048, path: '/files/p.pdf')];
  final deleted = <String>[];
  @override
  Future<List<PickedDoc>> pick() async => next;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

Future<AppController> controller(FakeFiles files) async {
  SharedPreferences.setMockInitialValues({});
  final c = AppController(apiKey: '', location: FakeLocation(), reachability: () async => true, files: files);
  await c.load();
  return c;
}

Future<void> openLibrary(WidgetTester t, AppController c) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('tab-library')));
  await t.pumpAndSettle();
}

/// Üç belge: Price (pdf), Contract (docx, halanan, şertnama), Deck (pptx).
Future<void> seed(AppController c, FakeFiles f) async {
  f.next = const [
    PickedDoc(name: 'Price.pdf', ext: 'pdf', size: 3000, path: '/files/p.pdf'),
    PickedDoc(name: 'Contract.docx', ext: 'docx', size: 1000, path: '/files/c.docx'),
    PickedDoc(name: 'Deck.pptx', ext: 'pptx', size: 2000, path: '/files/d.pptx'),
  ];
  await c.library.importDocs();
  final contract = c.library.docs.firstWhere((d) => d.title == 'Contract');
  await c.library.updateDoc(contract.id, categoryId: 'contracts', description: 'XYZ bilen ylalaşyk');
  await c.library.toggleFavorite(contract.id);
}

/// Kitaphana listesini öğe görünene kadar kaydırır.
Future<void> show(WidgetTester t, Finder f) async {
  await t.dragUntilVisible(f, find.byKey(const ValueKey('lib-list')), const Offset(0, -250));
  await t.pumpAndSettle();
}

/// Yatay çip satırında görünür yapıp dokunur.
Future<void> tapChip(WidgetTester t, String key) async {
  await t.drag(find.byKey(const ValueKey('lib-list')), const Offset(0, 3000)); // başa dön
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

String idOf(AppController c, String title) => c.library.docs.firstWhere((d) => d.title == title).id;

void main() {
  testWidgets('alt sekme: Karta ve Kitaphana; boş kitaphana; Resminama goş yersiz ekler', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await openLibrary(t, c);
    expect(find.text('Kitaphana'), findsWidgets);
    expect(find.text('Kitaphana boş. «Resminama goş» bilen başlaň'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('lib-add')));
    await t.pumpAndSettle();
    expect(c.library.docs.single.title, 'Price');
    expect(c.library.links, isEmpty);
    expect(find.byKey(ValueKey('recent-${idOf(c, 'Price')}')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tab-map')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheet-open')), findsOneWidget); // harita yerinde
  });

  testWidgets('bölümler, tür ve kategori süzgüçleri, halanlar, arama (açıklama dahil)', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await seed(c, f);
    await openLibrary(t, c);
    expect(find.text('Täze goşulanlar'), findsOneWidget);
    await show(t, find.byKey(ValueKey('fav-${idOf(c, 'Contract')}')));

    await tapChip(t, 'kind-word');
    expect(find.text('Täze goşulanlar'), findsNothing); // süzgüç açıkken yalnız sonuçlar
    expect(find.text('Contract'), findsOneWidget);
    expect(find.text('Price'), findsNothing);
    await t.tap(find.byKey(const ValueKey('kind-word'))); // ikinci dokunuş kaldırır
    await t.pumpAndSettle();

    await tapChip(t, 'cat-contracts');
    expect(find.text('Contract'), findsOneWidget);
    expect(find.text('Deck'), findsNothing);
    await tapChip(t, 'cat-contracts');

    await tapChip(t, 'filter-fav');
    expect(find.text('Contract'), findsOneWidget);
    expect(find.text('Deck'), findsNothing);
    await tapChip(t, 'filter-fav');

    await t.enterText(find.byKey(const ValueKey('lib-search')), 'ylalaşyk');
    await t.pumpAndSettle();
    expect(find.text('Contract'), findsOneWidget);
    expect(find.text('Price'), findsNothing);
    await t.enterText(find.byKey(const ValueKey('lib-search')), 'bolmaýan');
    await t.pumpAndSettle();
    expect(find.text('Hiç zat tapylmady'), findsOneWidget);
  });

  testWidgets('ızgara/sanaw geçişi ve sıralama (kalıcı)', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await seed(c, f);
    await openLibrary(t, c);
    await show(t, find.byKey(ValueKey('doc-card-${idOf(c, 'Deck')}'))); // başta ızgara
    await t.tap(find.byKey(const ValueKey('view-toggle')));
    await t.pumpAndSettle();
    await show(t, find.byKey(ValueKey('doc-row-${idOf(c, 'Contract')}')));
    expect(c.library.gridView, isFalse);

    await t.tap(find.byKey(const ValueKey('sort-menu')));
    await t.pumpAndSettle();
    await t.tap(find.text('Ölçegi boýunça').last);
    await t.pumpAndSettle();
    final rows = ['Price', 'Deck', 'Contract'].map((n) => t.getTopLeft(find.byKey(ValueKey('doc-row-${idOf(c, n)}'))).dy);
    expect(rows.toList(), orderedEquals([...rows]..sort()));
    expect(rows.first < rows.last, isTrue);

    final again = AppController(apiKey: '', location: FakeLocation(), reachability: () async => true, files: f);
    await again.load();
    expect(again.library.gridView, isFalse);
    expect(again.library.sort.name, 'size');
  });

  testWidgets('ayrıntı: bilgiler, halanlar, düzenle, ýere bagla/aýyr, aç, onaylı poz', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await c.addPlace(const Place(id: 'P', name: 'ABC Factory', lat: 30.1, lng: 120.0));
    await seed(c, f);
    await openLibrary(t, c);
    final id = idOf(c, 'Deck');
    await show(t, find.byKey(ValueKey('doc-card-$id')));
    await t.tap(find.byKey(ValueKey('doc-card-$id')));
    await t.pumpAndSettle();
    expect(find.text('PowerPoint'), findsOneWidget);
    expect(find.text('Deck.pptx'), findsOneWidget);
    expect(find.text('2 KB'), findsOneWidget);
    expect(find.text('Hiç bir ýere bagly däl'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('doc-fav')));
    await t.pumpAndSettle();
    expect(c.library.byId(id)!.favorite, isTrue);

    await t.tap(find.byKey(const ValueKey('doc-edit')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('edit-title')), 'ABC prezentasiýa');
    await t.enterText(find.byKey(const ValueKey('edit-desc')), 'Fabrika görüşmesinde ulanylar');
    await t.enterText(find.byKey(const ValueKey('edit-tags')), 'abc, 2026 ,');
    await t.tap(find.byKey(const ValueKey('edit-category')));
    await t.pumpAndSettle();
    await t.tap(find.text('Önüm kataloglary').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('edit-save')));
    await t.pumpAndSettle();
    final d = c.library.byId(id)!;
    expect([d.title, d.description, d.tags, d.categoryId],
        ['ABC prezentasiýa', 'Fabrika görüşmesinde ulanylar', ['abc', '2026'], 'catalog']);
    expect(find.text('ABC prezentasiýa'), findsWidgets);
    expect(find.text('Fabrika görüşmesinde ulanylar'), findsOneWidget);

    await t.ensureVisible(find.byKey(const ValueKey('doc-link')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('doc-link')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('link-place-P')));
    await t.pumpAndSettle();
    expect(c.library.locationsOf(id), ['P']);
    expect(find.text('ABC Factory'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('unlink-place-P')));
    await t.pumpAndSettle();
    expect(c.library.locationsOf(id), isEmpty);
    expect(c.library.byId(id), isNotNull);

    await t.tap(find.byKey(const ValueKey('doc-open')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(DocumentViewerScreen), findsOneWidget);
    Navigator.of(t.element(find.byType(DocumentViewerScreen))).pop();
    await t.pumpAndSettle();

    await t.dragUntilVisible(find.byKey(const ValueKey('doc-delete')),
        find.byKey(const ValueKey('doc-detail-list')), const Offset(0, -250));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('doc-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('rm-no')));
    await t.pumpAndSettle();
    expect(c.library.byId(id), isNotNull);
    await t.tap(find.byKey(const ValueKey('doc-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-delete-doc')));
    await t.pumpAndSettle();
    expect(c.library.byId(id), isNull);
    expect(f.deleted, ['/files/d.pptx']);
    expect(find.byType(DocDetailScreen), findsNothing); // kitaphanaya döndü
    expect(t.takeException(), isNull);
  });

  testWidgets('kategoriýalary dolandyr: goş, adyny üýtget, poz (belgeler Başga’ya)', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await seed(c, f);
    await openLibrary(t, c);
    await t.tap(find.byKey(const ValueKey('manage-categories')));
    await t.pumpAndSettle();
    expect(find.text('Önüm kataloglary'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cat-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cat-name')), 'Nusgalar');
    await t.tap(find.byKey(const ValueKey('cat-save')));
    await t.pumpAndSettle();
    final cat = c.library.categories.last;
    expect(cat.nameTk, 'Nusgalar');
    await c.library.updateDoc(idOf(c, 'Price'), categoryId: cat.id);

    await t.tap(find.byKey(ValueKey('cat-rename-${cat.id}')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cat-name')), 'Mysallar');
    await t.tap(find.byKey(const ValueKey('cat-save')));
    await t.pumpAndSettle();
    expect(find.text('Mysallar'), findsOneWidget);

    await t.tap(find.byKey(ValueKey('cat-delete-${cat.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-delete-cat')));
    await t.pumpAndSettle();
    expect(c.library.categoryById(cat.id), isNull);
    expect(c.library.byId(idOf(c, 'Price'))!.categoryId, 'other');
    expect(find.byKey(const ValueKey('cat-rename-company')), findsNothing); // hazır olan değişmez
  });

  testWidgets('ru dilinde Kitaphana metinleri', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await c.setLocale('ru');
    await openLibrary(t, c);
    expect(find.text('Библиотека'), findsWidgets);
    expect(find.text('Добавить документ'), findsOneWidget);
  });

  testWidgets('kaldığı yer varsa düğme «Dowam et» der; Soňky açylanlar tarih gösterir', (t) async {
    final f = FakeFiles();
    final c = await controller(f);
    await seed(c, f);
    final id = idOf(c, 'Price');
    await c.library.markOpened(id);
    await c.library.savePosition(id, 2);
    await openLibrary(t, c);
    await show(t, find.byKey(ValueKey('opened-$id')));
    expect(find.textContaining('Açylan: '), findsWidgets);
    await t.tap(find.byKey(ValueKey('opened-$id')));
    await t.pumpAndSettle();
    expect(find.text('Dowam et: 3-nji sahypa'), findsOneWidget);
  });
}
