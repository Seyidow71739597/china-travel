import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/map_layer.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/plan_codes.dart';
import 'package:travel_planner/models/travel_mode.dart';
import 'package:travel_planner/services/geo.dart';
import 'package:travel_planner/services/google_client.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/update_installer.dart';
import 'package:travel_planner/services/update_service.dart';
import 'package:travel_planner/state/app_controller.dart';

class FakeLocation implements LocationService {
  FakeLocation(this.value);
  final LatLng? value;
  @override
  Future<LatLng?> current() async => value;
}

class HangingLocation implements LocationService {
  @override
  Future<LatLng?> current() => Completer<LatLng?>().future;
}

class FakeUpdates implements UpdateService {
  UpdateResult result = const UpdateResult(
      UpdateStatus.available, UpdateInfo(version: '1.1.0', notes: '## tk\n- Täze', apkUrl: 'https://x/app.apk'));
  final seen = <String>[];
  @override
  Future<UpdateResult> check(String currentVersion) async {
    seen.add(currentVersion);
    return result;
  }
}

class FakeInstaller implements UpdateInstaller {
  final urls = <String>[];
  StreamController<double>? ctrl;
  @override
  Stream<double> install(String apkUrl) {
    urls.add(apkUrl);
    ctrl = StreamController<double>();
    return ctrl!.stream;
  }
}

class FakePhotos implements PhotoService {
  List<String> next = ['/photos/1.jpg'];
  final deleted = <String>[];
  @override
  Future<List<String>> pick(PhotoSource source) async => next;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class FakeClient extends GoogleClient {
  FakeClient() : super(key: 'K');
  Completer<void>? gate;

  @override
  Future<List<List<(int, int)?>>> routeMatrix(List<LatLng> pts, TravelMode mode) async {
    if (gate != null) await gate!.future;
    return [
      for (final a in pts) [for (final b in pts) (((a.$1 - b.$1).abs() * 1000).round(), 1)]
    ];
  }

  @override
  Future<Leg> route(LatLng a, LatLng b, TravelMode mode) async =>
      Leg(durationSec: 60, distanceM: 100, polyline: [a, b]);

  @override
  Future<List<PlaceCandidate>> searchText(String q) async =>
      [const PlaceCandidate(name: 'Yiwu', address: 'Zhejiang', lat: 29.3, lng: 120.1)];
}

Future<AppController> make({LatLng? loc = (30.0, 120.0), FakeClient? client}) async {
  final c = AppController(
    client: client ?? FakeClient(),
    location: FakeLocation(loc),
    reachability: () async => false,
  );
  await c.load();
  return c;
}

Place p(String id, double lat) => Place(id: id, name: id, lat: lat, lng: 120.0);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('eski kayıtlı ayarlar yok sayılır: hep araba, tek gün', () async {
    SharedPreferences.setMockInitialValues({'settings_v3': '{"mode":"walking","dailyHours":4}'});
    final c = AppController(client: FakeClient(), location: FakeLocation(null), reachability: () async => false);
    await c.load();
    expect(c.settings.mode, TravelMode.driving);
    expect(c.settings.dailyHours, isNull);
  });

  test('ilk açılış: tk, normal harita, boş liste', () async {
    final c = await make();
    expect(c.localeCode, 'tk');
    expect(c.mapLayer, MapLayer.normal);
    expect(c.places, isEmpty);
    expect(c.plan, isNull);
    expect(c.hasApiKey, isTrue);
  });

  test('anahtar yok → hasApiKey false', () async {
    final c = AppController(location: FakeLocation(null), apiKey: '');
    await c.load();
    expect(c.hasApiKey, isFalse);
  });

  test('ekle/güncelle/sil ve ayarlar kalıcı', () async {
    final c = await make();
    await c.addPlace(p('A', 30.1));
    await c.addPlace(p('B', 30.2));
    await c.updatePlace(c.places.first.copyWith(category: PlaceCategory.factory));
    await c.removePlace('B');
    await c.setLocale('ru');
    await c.setMapLayer(MapLayer.satellite);
    final c2 = await make();
    expect(c2.places.map((e) => e.id), ['A']);
    expect(c2.places.single.category, PlaceCategory.factory);
    expect(c2.localeCode, 'ru');
    expect(c2.mapLayer, MapLayer.satellite);
  });

  test('reorderPlaces: onReorderItem anlamı', () async {
    final c = await make();
    for (final x in ['A', 'B', 'C']) {
      await c.addPlace(p(x, 30.1));
    }
    await c.reorderPlaces(0, 2);
    expect(c.places.map((e) => e.id), ['B', 'C', 'A']);
  });

  test('planRoute konumla; yer eklemek planı siler; plan kalıcı', () async {
    final c = await make();
    await c.addPlace(p('A', 30.9));
    await c.addPlace(p('B', 30.1));
    await c.planRoute();
    expect(c.plan, isNotNull);
    expect(c.plan!.start, isNotNull);
    expect(c.plan!.days.first.stops.first.placeId, 'B');
    expect((await make()).plan, isNotNull);
    await c.addPlace(p('C', 30.5));
    expect(c.plan, isNull);
    await c.planRoute();
    expect(c.plan, isNotNull);
  });

  test('ad/not/kategori değişince plan kalır; süre değişince silinir', () async {
    final c = await make();
    await c.addPlace(p('A', 30.9));
    await c.planRoute();
    await c.updatePlace(c.places.single.copyWith(name: 'Yeni', note: 'n', category: PlaceCategory.office));
    expect(c.plan, isNotNull);
    await c.updatePlace(c.places.single.copyWith(visitMinutes: 120));
    expect(c.plan, isNull);
  });

  test('konum yok → plan var, noLocation', () async {
    final c = await make(loc: null);
    await c.addPlace(p('A', 30.9));
    await c.planRoute();
    expect(c.plan!.warnings, contains(PlanWarning.noLocation));
  });

  test('konum hiç cevap vermezse süre dolunca konumsuz plan çıkar', () {
    fakeAsync((async) {
      final c = AppController(
        client: FakeClient(),
        location: HangingLocation(),
        reachability: () async => false,
      );
      c.load();
      async.flushMicrotasks();
      c.addPlace(p('A', 30.9));
      async.flushMicrotasks();
      c.planRoute();
      async.elapse(const Duration(seconds: 31));
      expect(c.planning, isFalse);
      expect(c.plan, isNotNull);
      expect(c.plan!.warnings, contains(PlanWarning.noLocation));
    });
  });

  test('boş listede planRoute → noPlaces', () async {
    final c = await make();
    await c.planRoute();
    expect(c.plan, isNull);
    expect(c.lastError, AppError.noPlaces);
  });

  test('plan sırasında liste değişirse sonuç atılır', () async {
    final client = FakeClient()..gate = Completer<void>();
    final c = await make(client: client);
    await c.addPlace(p('A', 30.9));
    final f = c.planRoute();
    await Future<void>.delayed(Duration.zero);
    expect(c.planning, isTrue);
    await c.addPlace(p('B', 30.1));
    client.gate!.complete();
    await f;
    expect(c.plan, isNull);
    expect(c.planning, isFalse);
  });

  test('search ve placeFromCandidate kategoriyle', () async {
    final c = await make();
    final r = await c.search('yiwu');
    final place = c.placeFromCandidate(r.single, PlaceCategory.bazaar);
    expect((place.name, place.address, place.lat, place.category), ('Yiwu', 'Zhejiang', 29.3, PlaceCategory.bazaar));
  });

  test('parseInput + placeFromParsed koordinattan yer üretir', () async {
    final c = await make();
    final loc = await c.parseInput('https://www.google.com/maps/@30.274,120.155,15z');
    final place = await c.placeFromParsed(loc!);
    expect(place!.lat, closeTo(30.274, 1e-9));
    expect(c.placeFromMap((30.1, 120.2)).lat, 30.1);
  });

  test('checkOnline sahte erişilebilirlik sonucunu yazar', () async {
    final c = await make();
    await c.checkOnline();
    expect(c.online, isFalse);
  });

  test('addSamplePlaces: Çin içinde 6 yer, aralarında en az 50 km', () async {
    final c = await make();
    await c.addSamplePlaces();
    expect(c.places.length, 6);
    for (final a in c.places) {
      expect(CoordTransform.outOfChina(a.lat, a.lng), isFalse);
      expect(a.name, isNotEmpty);
      for (final b in c.places) {
        if (a.id == b.id) continue;
        expect(haversineMeters(a.lat, a.lng, b.lat, b.lng), greaterThan(50000));
      }
    }
    expect(c.places.map((p) => p.id).toSet().length, 6);
    expect((await make()).places.length, 6);
  });

  test('removePlace + restorePlace aynı yere geri koyar; clearPlaces hepsini siler', () async {
    final c = await make();
    for (final x in ['A', 'B', 'C']) {
      await c.addPlace(p(x, 30.1));
    }
    final b = c.places[1];
    await c.removePlace('B');
    await c.restorePlace(b, 1);
    expect(c.places.map((e) => e.id), ['A', 'B', 'C']);
    await c.planRoute();
    await c.clearPlaces();
    expect(c.places, isEmpty);
    expect(c.plan, isNull);
    expect((await make()).places, isEmpty);
  });

  test('gidildi: plan silinmez; yeniden hesapta yalnızca kalanlar; hepsi gidildiyse allVisited', () async {
    final c = await make();
    await c.addPlace(p('A', 30.9));
    await c.addPlace(p('B', 30.1));
    await c.planRoute();
    await c.toggleVisited('B');
    expect(c.placeById('B')!.visited, isTrue);
    expect(c.plan, isNotNull);
    await c.planRoute();
    final ids = c.plan!.days.expand((d) => d.stops).map((s) => s.placeId).toList();
    expect(ids, ['A']);
    await c.toggleVisited('A');
    await c.planRoute();
    expect(c.lastError, AppError.allVisited);
    await c.toggleVisited('A');
    expect(c.placeById('A')!.visited, isFalse);
  });

  test('fotoğraf ekle/sil', () async {
    final photos = FakePhotos();
    final c = AppController(
        client: FakeClient(), location: FakeLocation(null), reachability: () async => false, photos: photos);
    await c.load();
    await c.addPlace(p('A', 30.9));
    await c.addPhoto('A', PhotoSource.gallery);
    photos.next = ['/photos/2.jpg', '/photos/3.jpg']; // galeriden çoklu seçim
    await c.addPhoto('A', PhotoSource.gallery);
    photos.next = []; // vazgeçildi
    await c.addPhoto('A', PhotoSource.camera);
    expect(c.placeById('A')!.photos, ['/photos/1.jpg', '/photos/2.jpg', '/photos/3.jpg']);
    await c.removePhoto('A', '/photos/1.jpg');
    expect(c.placeById('A')!.photos, ['/photos/2.jpg', '/photos/3.jpg']);
    expect(photos.deleted, ['/photos/1.jpg']);
  });

  test('navigationUrl', () {
    expect(navigationUrl(p('A', 30.1), TravelMode.driving),
        'https://www.google.com/maps/dir/?api=1&destination=30.1,120.0&travelmode=driving');
    expect(navigationUrl(p('A', 30.1), TravelMode.walking), endsWith('travelmode=walking'));
  });

  test('güncelleme: kontrol, indirme ilerlemesi, çift basış, hata', () async {
    final updates = FakeUpdates();
    final installer = FakeInstaller();
    final c = AppController(
        client: FakeClient(),
        location: FakeLocation(null),
        reachability: () async => false,
        updates: updates,
        installer: installer,
        appVersion: () async => '1.0.0');
    await c.load();
    expect(c.update, isNull);
    await c.checkUpdate();
    expect(updates.seen, ['1.0.0']);
    expect(c.appVersion, '1.0.0');
    expect(c.update!.status, UpdateStatus.available);
    expect(c.checkingUpdate, isFalse);

    final done = c.installUpdate();
    await c.installUpdate(); // indirme sürerken ikinci basış yok sayılır
    expect(installer.urls, ['https://x/app.apk']);
    installer.ctrl!.add(0.4);
    await Future<void>.delayed(Duration.zero);
    expect(c.downloadProgress, 0.4);
    installer.ctrl!.add(1.0);
    await installer.ctrl!.close();
    await done;
    expect(c.downloadProgress, 1.0);
    expect(c.downloadFailed, isFalse);

    // hata: indirme durur, yeniden denenebilir
    final again = c.installUpdate();
    installer.ctrl!.addError('net');
    await installer.ctrl!.close();
    await again;
    expect(c.downloadFailed, isTrue);
    expect(c.downloadProgress, isNull);
    expect(installer.urls.length, 2);
  });
}
