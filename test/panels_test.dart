import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/services/file_service.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/update_installer.dart';
import 'package:travel_planner/services/update_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/files/document_viewer.dart';
import 'package:travel_planner/ui/panels/show_address_screen.dart';
import 'package:travel_planner/ui/panels/category_picker.dart';

class FakeLocation implements LocationService {
  @override
  Future<LatLng?> current() async => (30.0, 120.0);
}

class FakePhotos implements PhotoService {
  final deleted = <String>[];
  @override
  Future<List<String>> pick(PhotoSource source) async =>
      source == PhotoSource.camera ? ['/photos/camera.jpg'] : ['/photos/g1.jpg', '/photos/g2.jpg'];
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class FakeFiles implements FileService {
  int n = 0;
  List<PickedDoc>? next;
  final deleted = <String>[];
  @override
  Future<List<PickedDoc>> pick() async {
    if (next != null) return next!;
    n++;
    return [PickedDoc(name: 'Price$n.pdf', ext: 'pdf', size: 2048, path: '/files/$n.pdf')];
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class FakeUpdates implements UpdateService {
  FakeUpdates(this.result);
  UpdateResult result;
  @override
  Future<UpdateResult> check(String currentVersion) async => result;
}

class FakeInstaller implements UpdateInstaller {
  final urls = <String>[];
  @override
  Stream<double> install(String apkUrl) async* {
    urls.add(apkUrl);
    yield 0.5;
  }
}

Future<AppController> controller(
    {PhotoService? photos, FileService? files, UpdateService? updates, UpdateInstaller? installer}) async {
  SharedPreferences.setMockInitialValues({});
  final c =
      AppController(
          apiKey: '',
          location: FakeLocation(),
          reachability: () async => true,
          photos: photos,
          files: files,
          updates: updates,
          installer: installer,
          appVersion: () async => '1.0.0');
  await c.load();
  return c;
}

Future<void> pump(WidgetTester t, AppController c) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  // alt panel başta kapalı; liste görünsün diye açılır (panel davranışı home_test'te)
  await t.tap(find.byKey(const ValueKey('sheet-open')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('yer ekle: koordinat + Fabrik + Ýatda sakla', (t) async {
    final c = await controller();
    await pump(t, c);
    await t.tap(find.text('Ýer goş').first);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('link-field')), '30.27,120.15');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('link-apply')));
    await t.pumpAndSettle();
    // düz koordinat: sistem sorusu
    await t.tap(find.text('Google Maps (Hytaý)'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('name-field')), 'Fabrik 1');
    await t.enterText(find.byKey(const ValueKey('website-field')), 'fabrik1.cn');
    await t.tap(find.byKey(const ValueKey('cat-factory')));
    await t.pumpAndSettle();
    await t.tap(find.text('Ýatda sakla'));
    await t.pumpAndSettle();
    expect(c.places.length, 1);
    expect(c.places.single.category, PlaceCategory.factory);
    expect(c.places.single.name, 'Fabrik 1');
    expect(c.places.single.lat, closeTo(30.27, 1e-9));
    expect(c.places.single.website, 'fabrik1.cn');
  });

  testWidgets('yer ekle: kategori seçilmezse «Ýer» (konum)', (t) async {
    final c = await controller();
    await pump(t, c);
    await t.tap(find.text('Ýer goş').first);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('link-field')), '30.27,120.15');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('link-apply')));
    await t.pumpAndSettle();
    await t.tap(find.text('Google Maps (Hytaý)'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('name-field')), 'Ýer 1');
    await t.tap(find.text('Ýatda sakla'));
    await t.pumpAndSettle();
    expect(c.places.single.category, PlaceCategory.location);
  });

  testWidgets('yer detayı: site düzenlenir, aç butonu görünür', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
    await pump(t, c);
    await t.tap(find.text('Bazar A'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-website')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('website-detail')), 'bazar.cn');
    await t.pumpAndSettle();
    expect(c.places.single.website, 'bazar.cn');
    expect(find.byKey(const ValueKey('open-website')), findsOneWidget);
  });

  testWidgets('listede sola kaydırınca silinir, Yzyna al geri getirir', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
    await c.addPlace(const Place(id: 'B', name: 'Market B', lat: 30.2, lng: 120.0));
    await pump(t, c);
    await t.drag(find.text('Bazar A'), const Offset(-500, 0));
    await t.pumpAndSettle();
    expect(c.places.map((e) => e.id), ['B']);
    await t.tap(find.text('Yzyna al'));
    await t.pumpAndSettle();
    expect(c.places.map((e) => e.id), ['A', 'B']);
  });

  testWidgets('ayarlar: Ähli ýerleri poz onayla siler, Ýatyr ile silmez', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'A', lat: 30.1, lng: 120.0));
    await pump(t, c);
    await t.tap(find.byKey(const ValueKey('open-settings')));
    await t.pumpAndSettle();
    // depolama kartı listeyi uzattı: düğme aşağıda
    await t.dragUntilVisible(find.text('Ähli ýerleri poz'), find.byType(Scrollable).first, const Offset(0, -200));
    await t.pumpAndSettle();
    await t.tap(find.text('Ähli ýerleri poz'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('rm-no')));
    await t.pumpAndSettle();
    expect(c.places.length, 1);
    await t.tap(find.text('Ähli ýerleri poz'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-delete-all')));
    await t.pumpAndSettle();
    expect(c.places, isEmpty);
  });

  testWidgets('yer detayı: süre + ve sil', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
    await pump(t, c);
    await t.tap(find.text('Bazar A'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('visit-plus')));
    await t.pumpAndSettle();
    expect(c.places.single.visitMinutes, 75);
    await t.tap(find.byKey(const ValueKey('visit-minus')));
    await t.tap(find.byKey(const ValueKey('visit-minus')));
    await t.pumpAndSettle();
    expect(c.places.single.visitMinutes, 45);
    final del = find.byKey(const ValueKey('hold-delete'));
    await t.ensureVisible(del);
    await t.pumpAndSettle();
    // kısa dokunuş silmez (yanlışlıkla silme olmasın)
    await t.tap(del);
    await t.pumpAndSettle();
    expect(c.places.length, 1);
    // yarıda bırakılan basış da silmez
    var g = await t.startGesture(t.getCenter(del));
    await t.pump(const Duration(milliseconds: 400));
    await g.up();
    await t.pumpAndSettle();
    expect(c.places.length, 1);
    // basılı tutunca dolar, ✓ «Pozuldy» görünür, sonra silinir
    g = await t.startGesture(t.getCenter(del));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Pozuldy'), findsOneWidget);
    await g.up();
    await t.pumpAndSettle();
    expect(c.places, isEmpty);
  });

  testWidgets('ayarlar: yalnızca dil; Русский seçilir', (t) async {
    final c = await controller();
    await pump(t, c);
    await t.tap(find.byKey(const ValueKey('open-settings')));
    await t.pumpAndSettle();
    expect(find.text('Pyýada'), findsNothing);
    expect(find.text('Günüň başlangyjy'), findsNothing);
    await t.tap(find.text('Русский'));
    await t.pumpAndSettle();
    expect(c.localeCode, 'ru');
    expect(find.text('Настройки'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Добавить тестовые места'), 200);
    await t.pumpAndSettle();
    await t.tap(find.text('Добавить тестовые места'));
    await t.pumpAndSettle();
    expect(c.places.length, 6);
    expect(find.text('Настройки'), findsNothing); // ana ekrana döndü
  });

  testWidgets('yer detayı: Baryldy anahtarı ve suratlar (ekle, büyüt, poz)', (t) async {
    final photos = FakePhotos();
    final c = await controller(photos: photos);
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
    await pump(t, c);
    await t.tap(find.text('Bazar A'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('visited-switch')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('visited-switch')));
    await t.pumpAndSettle();
    expect(c.places.single.visited, isTrue);
    expect(find.text('SURATLAR'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('photo-gallery')));
    await t.tap(find.byKey(const ValueKey('photo-gallery')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('photo-camera')));
    await t.pumpAndSettle();
    expect(c.places.single.photos, ['/photos/g1.jpg', '/photos/g2.jpg', '/photos/camera.jpg']);
    expect(find.byKey(const ValueKey('photo-2')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('photo-0')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('delete-photo')));
    await t.pumpAndSettle();
    expect(c.places.single.photos, ['/photos/g2.jpg', '/photos/camera.jpg']);
    expect(photos.deleted, ['/photos/g1.jpg']);
    expect(t.takeException(), isNull);
  });

  testWidgets('yer detayı: Resminamalar (ekle, listele, onaylı poz)', (t) async {
    final files = FakeFiles();
    final c = await controller(files: files);
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
    await pump(t, c);
    await t.tap(find.text('Bazar A'));
    await t.pumpAndSettle();
    expect(find.text('RESMINAMALAR'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('add-file')));
    await t.tap(find.byKey(const ValueKey('add-file')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('add-file')));
    await t.pumpAndSettle();
    expect(find.text('Price1'), findsOneWidget);
    expect(find.text('Price2'), findsOneWidget);
    expect(find.textContaining('2 KB'), findsNWidgets(2));
    final id = c.library.docs.firstWhere((d) => d.title == 'Price1').id;
    // yer ekranında belge silinmez, yalnız bağlantı kalkar
    await t.ensureVisible(find.byKey(ValueKey('unlink-file-$id')));
    await t.tap(find.byKey(ValueKey('unlink-file-$id')));
    await t.pumpAndSettle();
    expect(c.library.docsFor('A').map((d) => d.title), ['Price2']);
    expect(c.library.docs, hasLength(2));
    expect(files.deleted, isEmpty);
    expect(find.text('Price1'), findsNothing);
    // kütüphanedeki belge yeniden bağlanır (kopya yok)
    await t.ensureVisible(find.byKey(const ValueKey('add-from-library')));
    await t.tap(find.byKey(const ValueKey('add-from-library')));
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('lib-pick-${c.library.docsFor('A').single.id}')), findsNothing); // zaten bağlı
    await t.tap(find.byKey(ValueKey('lib-pick-$id')));
    await t.pumpAndSettle();
    expect(c.library.docsFor('A'), hasLength(2));
    expect(c.library.docs, hasLength(2));
    await t.tap(find.text('Price2')); // belgeye dokunmak görüntüleyiciyi açar
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(DocumentViewerScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('yer detayı: küçük harita, telefon, EN/ZH alanlar, Adresi görkez', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0, address: 'Futian'));
    await pump(t, c);
    await t.tap(find.text('Bazar A'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('mini-map')), findsOneWidget);
    expect(find.text('Futian'), findsOneWidget);

    await t.enterText(find.byKey(const ValueKey('phone-detail')), '+86 138 0000');
    await t.pump();
    expect(c.places.single.phone, '+86 138 0000');
    expect(find.byKey(const ValueKey('call-phone')), findsOneWidget);

    await t.ensureVisible(find.byKey(const ValueKey('names-section')));
    await t.tap(find.byKey(const ValueKey('names-section')));
    await t.pumpAndSettle();
    for (final (key, value) in [
      ('name-en', 'ABC Market'),
      ('name-zh', '义乌市场'),
      ('address-en', 'Futian Rd'),
      ('address-zh', '福田路'),
    ]) {
      await t.ensureVisible(find.byKey(ValueKey(key)));
      await t.enterText(find.byKey(ValueKey(key)), value);
      await t.pump();
    }
    final p = c.places.single;
    expect([p.nameEn, p.nameZh, p.addressEn, p.addressZh], ['ABC Market', '义乌市场', 'Futian Rd', '福田路']);

    await t.ensureVisible(find.byKey(const ValueKey('show-address')));
    await t.tap(find.byKey(const ValueKey('show-address')));
    await t.pumpAndSettle();
    expect(find.byType(ShowAddressScreen), findsOneWidget);
    expect(find.text('义乌市场'), findsOneWidget);
    expect(find.text('福田路'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('ayarlar: Kitaphana depolama bilgisi', (t) async {
    final files = FakeFiles()
      ..next = const [
        PickedDoc(name: 'A.pdf', ext: 'pdf', size: 2048, path: '/yok/a.pdf'),
        PickedDoc(name: 'B.docx', ext: 'docx', size: 1024, path: '/yok/b.docx'),
      ];
    final c = await controller(files: files);
    await c.library.importDocs();
    await pump(t, c);
    await t.tap(find.byKey(const ValueKey('open-settings')));
    await t.pumpAndSettle();
    await t.dragUntilVisible(
        find.byKey(const ValueKey('storage-card')), find.byType(Scrollable).first, const Offset(0, -200));
    for (var i = 0; i < 4; i++) {
      // dosya kontrolü gerçek disk işlemi: sırayla tamamlansın
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
    }
    expect(find.text('Resminama ammary'), findsOneWidget);
    expect(find.text('3 KB'), findsOneWidget);
    expect(find.byKey(const ValueKey('storage-missing')), findsOneWidget); // ikisi de diskte yok
  });

  testWidgets('ayarlar: güncelleme yok → iň täze; var → notlar ve Ýükle', (t) async {
    final updates = FakeUpdates(const UpdateResult(UpdateStatus.upToDate));
    final installer = FakeInstaller();
    final c = await controller(updates: updates, installer: installer);
    await pump(t, c);
    await t.tap(find.byKey(const ValueKey('open-settings')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const ValueKey('check-update')), 200);
    await t.ensureVisible(find.byKey(const ValueKey('check-update')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('check-update')));
    await t.pumpAndSettle();
    expect(find.text('Wersiýa: 1.0.0'), findsOneWidget);
    expect(find.text('Siz iň täze wersiýada'), findsOneWidget);
    expect(find.byKey(const ValueKey('download-update')), findsNothing);

    updates.result = const UpdateResult(UpdateStatus.available,
        UpdateInfo(version: '1.1.0', notes: '## tk\n- Surat goşmak\n## ru\n- Фото', apkUrl: 'https://x/a.apk'));
    await t.tap(find.byKey(const ValueKey('check-update')));
    await t.pumpAndSettle();
    expect(find.text('Täze wersiýa: 1.1.0'), findsOneWidget);
    expect(find.text('- Surat goşmak'), findsOneWidget);
    expect(find.text('- Фото'), findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('download-update')));
    await t.tap(find.byKey(const ValueKey('download-update')));
    await t.pumpAndSettle();
    expect(installer.urls, ['https://x/a.apk']);

    updates.result = const UpdateResult(UpdateStatus.error);
    await t.tap(find.byKey(const ValueKey('check-update')));
    await t.pumpAndSettle();
    expect(find.text('Täzelenmäni barlap bolmady'), findsOneWidget);
  });

  testWidgets('kategori seçici: yalnızca seçilenin adı görünür, dokununca değişir', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
    await pump(t, c);
    await t.tap(find.text('Bazar A'));
    await t.pumpAndSettle();
    final picker = find.byType(CategoryPicker);
    expect(find.descendant(of: picker, matching: find.text('Başga')), findsOneWidget);
    expect(find.descendant(of: picker, matching: find.text('Market')), findsNothing);
    await t.tap(find.byKey(const ValueKey('cat-market')));
    await t.pumpAndSettle();
    expect(c.places.single.category, PlaceCategory.market);
    expect(find.descendant(of: picker, matching: find.text('Market')), findsOneWidget);
    expect(find.descendant(of: picker, matching: find.text('Başga')), findsNothing);
    expect(t.takeException(), isNull);
  });

  group('güncelleme pencereleri', () {
    const notes = '## tk\n- Täze karta\n\n## ru\n- Новая карта';
    UpdateService available() => FakeUpdates(const UpdateResult(
        UpdateStatus.available, UpdateInfo(version: '1.1.0', notes: notes, apkUrl: 'https://x/app.apk')));

    Future<void> open(WidgetTester t, AppController c) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
      await t.pumpAndSettle();
      await c.startupChecks();
      await t.pumpAndSettle();
    }

    testWidgets('açılışta yeni sürüm: değişiklikler seçili dilde; «Soňrak» kapatır', (t) async {
      final c = await controller(updates: available());
      await open(t, c);
      expect(find.byKey(const ValueKey('update-dialog')), findsOneWidget);
      expect(find.text('Täze wersiýa: 1.1.0'), findsOneWidget);
      expect(find.text('- Täze karta'), findsOneWidget);
      expect(find.textContaining('Новая'), findsNothing);
      await t.tap(find.byKey(const ValueKey('update-later')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('update-dialog')), findsNothing);
      expect(c.updatePrompt, isNull);
    });

    testWidgets('«Täzele» indirmeyi başlatır ve Sazlamalarda ilerleme görünür', (t) async {
      final installer = FakeInstaller();
      final c = await controller(updates: available(), installer: installer);
      await open(t, c);
      await t.tap(find.byKey(const ValueKey('update-now')));
      await t.pumpAndSettle();
      expect(installer.urls, ['https://x/app.apk']);
      expect(find.byKey(const ValueKey('check-update')), findsOneWidget);
    });

    testWidgets('güncellemeden sonra ilk açılışta «näme täze» bir kez görünür', (t) async {
      SharedPreferences.setMockInitialValues({'update_pending': '{"version":"1.0.0","notes":"## tk\\n- Täze karta"}'});
      final c = AppController(
          apiKey: '',
          location: FakeLocation(),
          reachability: () async => false,
          onlineRetryDelay: Duration.zero,
          appVersion: () async => '1.0.0');
      await c.load();
      await open(t, c);
      expect(find.byKey(const ValueKey('whats-new')), findsOneWidget);
      expect(find.text('- Täze karta'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('whats-new-ok')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('whats-new')), findsNothing);
      expect(c.whatsNew, isNull);
    });
  });
}
