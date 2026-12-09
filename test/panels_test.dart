import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/update_installer.dart';
import 'package:travel_planner/services/update_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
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

Future<AppController> controller({PhotoService? photos, UpdateService? updates, UpdateInstaller? installer}) async {
  SharedPreferences.setMockInitialValues({});
  final c =
      AppController(
          apiKey: '',
          location: FakeLocation(),
          reachability: () async => true,
          photos: photos,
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
    await t.tap(find.text('Ähli ýerleri poz'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ýatyr'));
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

  testWidgets('ayarlar: güncelleme yok → iň täze; var → notlar ve Ýükle', (t) async {
    final updates = FakeUpdates(const UpdateResult(UpdateStatus.upToDate));
    final installer = FakeInstaller();
    final c = await controller(updates: updates, installer: installer);
    await pump(t, c);
    await t.tap(find.byKey(const ValueKey('open-settings')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('check-update')));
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
}
