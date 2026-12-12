import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/map_layer.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/plan_codes.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/models/travel_mode.dart';
import 'package:travel_planner/models/trip.dart';
import 'package:travel_planner/services/airports.dart';
import 'package:travel_planner/services/china_regions.dart';
import 'package:travel_planner/services/file_service.dart';
import 'package:travel_planner/services/geo.dart';
import 'package:travel_planner/services/google_client.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/route_client.dart';
import 'package:travel_planner/services/update_installer.dart';
import 'package:travel_planner/services/update_service.dart';
import 'package:travel_planner/state/app_controller.dart';

class FakeLocation implements LocationService {
  FakeLocation(this.value);
  final LatLng? value;
  @override
  Future<LatLng?> current() async => value;
}

class CountingLocation implements LocationService {
  CountingLocation(this.value);
  final LatLng? value;
  int calls = 0;
  @override
  Future<LatLng?> current() async {
    calls++;
    return value;
  }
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

class FakeFiles implements FileService {
  List<PickedDoc> next = const [PickedDoc(name: 'Price.pdf', ext: 'pdf', size: 2048, path: '/files/1.pdf')];
  final deleted = <String>[];
  @override
  Future<List<PickedDoc>> pick() async => next;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

AppController withFiles(FakeFiles files) =>
    AppController(client: FakeClient(), location: FakeLocation(null), reachability: () async => false, files: files);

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

class FakeOrs implements RouteClient {
  int routeCalls = 0;
  @override
  Future<List<List<(int, int)?>>> routeMatrix(List<LatLng> pts, TravelMode mode) async => [
        for (final a in pts) [for (final b in pts) (((a.$1 - b.$1).abs() * 2000).round(), 7)]
      ];
  @override
  Future<Leg> route(LatLng a, LatLng b, TravelMode mode) async {
    routeCalls++;
    return Leg(durationSec: 90, distanceM: 1500, polyline: [a, b]);
  }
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

  test('şäher tertibi plana geçýär: şäherler tertipde, gün şäheri bellenýär', () async {
    final c = await make();
    await c.addPlace(p('A', 30.9));
    await c.addPlace(p('B', 40.1));
    await c.saveTrip(c.trip.copyWith(stages: const [
      TripStage(name: 'Demirgazyk', point: (40.0, 120.0)),
      TripStage(name: 'Günorta', point: (31.0, 120.0)),
    ], startDate: DateTime(2026, 12, 16), endDate: DateTime(2026, 12, 16)));
    await c.planRoute();
    expect(c.plan!.days.map((d) => (d.stage, d.stops.single.placeId)), [(0, 'B'), (1, 'A')]);
    expect(c.plan!.warnings, contains(PlanWarning.beyondEndDate));
  });

  test('zawod saparynyň taýýar planı: ýerler (GCJ-02), şäherler, seneler, gelýän howa menzili; gaýtalanmaýar', () async {
    final c = await make();
    await c.addPlace(p('Bar', 30.0));
    const preset = """{
      "startDate": "2026-12-16", "endDate": "2026-12-30", "arrivalCode": "URC",
      "stages": [{"name": "Huocheng", "lat": 44.05, "lng": 80.87}, {"name": "Beijing", "lat": 39.90, "lng": 116.40}],
      "places": [
        {"name": "Winming", "category": "factory", "lat": 44.05, "lng": 80.87, "note": "salgy anyklanmaly",
         "website": "", "nameEn": "Winming", "addressEn": "Huocheng", "visitMinutes": 120},
        {"name": "Bar", "category": "other", "lat": 1, "lng": 1}
      ]
    }""";
    expect(await c.addTripPreset(preset), 1);
    final w = c.places.firstWhere((x) => x.name == 'Winming');
    expect((w.category, w.note, w.visitMinutes, w.addressEn), (PlaceCategory.factory, 'salgy anyklanmaly', 120, 'Huocheng'));
    expect(w.lat, isNot(44.05), reason: 'WGS-84 → GCJ-02');
    expect(w.lat, closeTo(44.05, 0.01));
    expect(c.trip.stages.map((s) => s.name), ['Huocheng', 'Beijing']);
    expect(c.trip.stages.first.point.$1, closeTo(44.05, 0.01));
    expect((c.trip.startDate, c.trip.endDate), (DateTime(2026, 12, 16), DateTime(2026, 12, 30)));
    expect(c.trip.arrivalCode, 'URC');
    expect(await c.addTripPreset(preset), 0);
    expect(c.places.where((x) => x.name == 'Winming'), hasLength(1));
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

  test('yer ekranından belge: kütüphaneye eklenir ve yere bağlanır; kalıcı', () async {
    final files = FakeFiles();
    final c = withFiles(files);
    await c.load();
    await c.addPlace(p('A', 30.9));
    await c.library.importDocs(linkTo: 'A');
    expect(c.library.docsFor('A').single.originalFileName, 'Price.pdf');
    final c2 = withFiles(files);
    await c2.load();
    expect(c2.library.docsFor('A').single.title, 'Price');
    expect(files.deleted, isEmpty);
  });

  test('kütüphane değişince AppController dinleyicileri haberdar olur', () async {
    final c = withFiles(FakeFiles());
    await c.load();
    var n = 0;
    c.addListener(() => n++);
    await c.library.importDocs();
    expect(n, greaterThan(0));
  });

  test('yer silinip geri alınırsa bağlantı kalır; silinmiş kalırsa açılışta bağlantı gider, belge kalır', () async {
    final files = FakeFiles();
    final c = withFiles(files);
    await c.load();
    await c.addPlace(p('A', 30.9));
    final d = (await c.library.importDocs(linkTo: 'A')).single;
    final place = c.placeById('A')!;
    await c.removePlace('A');
    await c.restorePlace(place, 0);
    expect(c.library.docsFor('A'), hasLength(1));
    await c.removePlace('A');
    final c2 = withFiles(files);
    await c2.load();
    expect(c2.library.links, isEmpty);
    expect(c2.library.byId(d.id), isNotNull);
    expect(files.deleted, isEmpty);
  });

  test('hepsini sil: yer bağlantıları gider, kütüphane belgeleri kalır', () async {
    final files = FakeFiles();
    final c = withFiles(files);
    await c.load();
    await c.addPlace(p('A', 30.9));
    await c.library.importDocs(linkTo: 'A');
    await c.clearPlaces();
    expect(c.library.links, isEmpty);
    expect(c.library.docs, hasLength(1));
    expect(files.deleted, isEmpty);
  });

  test('soru-cevap: atamalar silinen yerle gider (açılışta / hepsini sil), ziyaretler kalır; dinleyici haberdar',
      () async {
    final c = withFiles(FakeFiles());
    await c.load();
    await c.addPlace(p('A', 30.9));
    await c.addPlace(p('B', 31.0));
    var n = 0;
    c.addListener(() => n++);
    final q = (await c.qa.createTemplate(title: 'MOQ?', type: AnswerType.number))!;
    expect(n, greaterThan(0));
    await c.qa.assign('A', [q.id]);
    await c.qa.assign('B', [q.id]);
    final v = await c.qa.startVisit('A', 'A');
    await c.removePlace('A');
    final c2 = withFiles(FakeFiles());
    await c2.load();
    expect(c2.qa.questionsFor('A'), isEmpty);
    expect(c2.qa.questionsFor('B'), hasLength(1));
    expect(c2.qa.visitById(v.id), isNotNull);
    await c2.clearPlaces();
    expect(c2.qa.questionsFor('B'), isEmpty);
  });

  test('bölge verisi yüklenir; hata olursa null kalır, çökmez', () async {
    const r = ChinaRegions(outline: [], provinces: []);
    final ok = AppController(
        client: FakeClient(), location: FakeLocation(null), reachability: () async => false,
        regionsLoader: () async => r);
    await ok.loadRegions();
    expect(ok.regions, same(r));
    final bad = AppController(
        client: FakeClient(), location: FakeLocation(null), reachability: () async => false,
        regionsLoader: () async => throw const FormatException('bozuk'));
    await bad.loadRegions();
    expect(bad.regions, isNull);
  });

  test('navigationUrl', () {
    expect(navigationUrl(p('A', 30.1), TravelMode.driving),
        'https://www.google.com/maps/dir/?api=1&destination=30.1,120.0&travelmode=driving');
    expect(navigationUrl(p('A', 30.1), TravelMode.walking), endsWith('travelmode=walking'));
  });

  test('bağlantı kontrolü: ilk deneme olmazsa bir kez daha denenir', () async {
    var calls = 0;
    var answers = [false, true];
    final c = AppController(
        location: FakeLocation(null),
        apiKey: '',
        reachability: () async => answers[calls++],
        onlineRetryDelay: Duration.zero);
    await c.checkOnline();
    expect((calls, c.online), (2, true));
    calls = 0;
    answers = [false, false];
    await c.checkOnline();
    expect((calls, c.online), (2, false));
    calls = 0;
    answers = [true];
    await c.checkOnline();
    expect((calls, c.online), (1, true));
  });

  AppController updCtrl(FakeUpdates updates, String version, {bool online = true, FakeInstaller? installer}) =>
      AppController(
          client: FakeClient(),
          location: FakeLocation(null),
          reachability: () async => online,
          onlineRetryDelay: Duration.zero,
          updates: updates,
          installer: installer ?? FakeInstaller(),
          appVersion: () async => version);

  test('açılışta yeni sürüm sorulur; «Soňrak» o sürümü bir daha sormaz; internetsiz sormaz', () async {
    final updates = FakeUpdates();
    final off = updCtrl(updates, '1.0.0', online: false);
    await off.load();
    await off.startupChecks();
    expect(updates.seen, isEmpty);
    expect(off.updatePrompt, isNull);

    final c = updCtrl(updates, '1.0.0');
    await c.load();
    await c.startupChecks();
    expect(c.updatePrompt?.version, '1.1.0');
    await c.dismissUpdatePrompt();
    expect(c.updatePrompt, isNull);
    final again = updCtrl(updates, '1.0.0');
    await again.load();
    await again.startupChecks();
    expect(again.updatePrompt, isNull);
    expect(again.update?.status, UpdateStatus.available); // Sazlamalarda yine görünür
  });

  test('güncelleme kurulunca ilk açılışta değişiklik notu bir kez gösterilir', () async {
    final updates = FakeUpdates();
    final installer = FakeInstaller();
    final old = updCtrl(updates, '1.0.0', installer: installer);
    await old.load();
    await old.startupChecks();
    final done = old.installUpdate();
    installer.ctrl!.add(1.0);
    await installer.ctrl!.close();
    await done;

    // kurulum iptal edildi: hâlâ eski sürüm, not yok
    final cancelled = updCtrl(updates, '1.0.0');
    await cancelled.load();
    await cancelled.startupChecks();
    expect(cancelled.whatsNew, isNull);

    final updated = updCtrl(updates, '1.1.0');
    await updated.load();
    await updated.startupChecks();
    expect((updated.whatsNew?.version, updated.whatsNew?.notes), ('1.1.0', '## tk\n- Täze'));
    await updated.dismissWhatsNew();
    expect(updated.whatsNew, isNull);
    final later = updCtrl(updates, '1.1.0');
    await later.load();
    await later.startupChecks();
    expect(later.whatsNew, isNull);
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

  group('gezi başlangıcı', () {
    const can = (23.39, 113.30);

    test('ilk açılışta kurulum gerekir; Soňrak bir daha sormaz', () async {
      final c = await make();
      expect(c.needsSetup, isTrue);
      await c.skipSetup();
      expect(c.needsSetup, isFalse);
      final again = await make();
      expect(again.needsSetup, isFalse);
      expect(again.trip.arrival, isNull);
    });

    test('saveTrip kalıcı, planı siler; havalimanı WGS → GCJ', () async {
      final c = await make();
      await c.addPlace(p('H', 30.2));
      await c.planRoute();
      expect(c.plan, isNotNull);
      final a = kAirports.firstWhere((a) => a.code == 'CAN');
      final t = c.tripWithAirport(c.trip, a).copyWith(firstDestinationId: 'H');
      final g = CoordTransform.wgs84ToGcj02(a.lat, a.lng);
      expect(t.arrival, (g.lat, g.lng));
      expect(t.arrivalCode, 'CAN');
      expect(t.arrivalName, a.name);
      await c.saveTrip(t);
      expect(c.plan, isNull);
      expect(c.needsSetup, isFalse);
      final again = await make();
      expect(again.trip.firstDestinationId, 'H');
      expect(again.trip.arrivalCode, 'CAN');
    });

    test('ilk hedef gidilmediyse kart ve tahmini yol; gidildiyse kart yok', () async {
      final c = AppController(location: FakeLocation(null), reachability: () async => false, apiKey: '');
      await c.load();
      await c.addPlace(p('H', 23.5));
      await c.saveTrip(const TripSettings(arrival: can, arrivalName: 'Baiyun', firstDestinationId: 'H'));
      expect(c.firstDestination?.id, 'H');
      expect(c.arrivalLeg, isNotNull);
      expect(c.arrivalLeg!.estimated, isTrue);
      expect(c.arrivalNavigationUrl(),
          'https://www.google.com/maps/dir/?api=1&origin=23.39,113.3&destination=23.5,120.0&travelmode=driving');
      await c.toggleVisited('H');
      expect(c.firstDestination, isNull);
      expect(c.arrivalLeg, isNull);
    });

    test('anahtar varsa varış yolu Google ile', () async {
      final c = await make();
      await c.addPlace(p('H', 23.5));
      await c.saveTrip(const TripSettings(arrival: can, firstDestinationId: 'H'));
      expect(c.arrivalLeg!.estimated, isFalse);
      expect(c.arrivalLeg!.durationSec, 60);
    });

    test('planRoute: konum yok → havalimanından, ilk hedef ilk durak', () async {
      final c = await make(loc: null);
      await c.addPlace(p('A', 23.4));
      await c.addPlace(p('H', 30.9));
      await c.saveTrip(const TripSettings(arrival: can, firstDestinationId: 'H'));
      await c.planRoute();
      expect(c.plan!.start, can);
      expect(c.plan!.warnings, contains(PlanWarning.startAirport));
      expect(c.plan!.days.first.stops.first.placeId, 'H');
    });

    test('konum açıklaması bir kez', () async {
      final c = await make();
      expect(c.locationExplained, isFalse);
      await c.markLocationExplained();
      expect((await make()).locationExplained, isTrue);
    });
  });

  group('OpenRouteService', () {
    test('Google anahtarı yok, ORS var: gerçek yol, noApiKey yok, harita yine OSM', () async {
      final ors = FakeOrs();
      final c = AppController(apiKey: '', orsClient: ors, location: FakeLocation((30.0, 120.0)),
          reachability: () async => false);
      await c.load();
      expect(c.hasApiKey, isFalse);
      expect(c.hasRoadRouting, isTrue);
      await c.addPlace(p('A', 30.2));
      await c.planRoute();
      final leg = c.plan!.days.first.stops.first.legFromPrev;
      expect(leg.estimated, isFalse);
      expect(leg.durationSec, 90);
      expect(c.plan!.warnings, isNot(contains(PlanWarning.noApiKey)));
    });

    test('ORS ile varış yolu', () async {
      final c = AppController(apiKey: '', orsClient: FakeOrs(), location: FakeLocation(null),
          reachability: () async => false);
      await c.load();
      await c.addPlace(p('H', 23.5));
      await c.saveTrip(const TripSettings(arrival: (23.39, 113.30), firstDestinationId: 'H'));
      expect(c.arrivalLeg!.estimated, isFalse);
      expect(c.arrivalLeg!.distanceM, 1500);
    });

    test('ikisi de yok: tahmin, noApiKey', () async {
      final c = AppController(apiKey: '', orsKey: '', location: FakeLocation((30.0, 120.0)),
          reachability: () async => false);
      await c.load();
      expect(c.hasRoadRouting, isFalse);
      await c.addPlace(p('A', 30.2));
      await c.planRoute();
      expect(c.plan!.days.first.stops.first.legFromPrev.estimated, isTrue);
      expect(c.plan!.warnings, contains(PlanWarning.noApiKey));
    });
  });

  test('rota başlangıcı gerçek Çin sınırına göre: sınır dışındaki konum yerine havalimanı', () async {
    // Yalnızca 29..31 / 119..121 karesi «Çin» (WGS).
    const r = ChinaRegions(outline: [
      [(29.0, 119.0), (29.0, 121.0), (31.0, 121.0), (31.0, 119.0), (29.0, 119.0)]
    ], provinces: []);
    final c = AppController(client: FakeClient(), location: FakeLocation((40.0, 116.0)),
        reachability: () async => false, regionsLoader: () async => r);
    await c.load();
    await c.loadRegions();
    await c.addPlace(p('A', 30.2));
    await c.saveTrip(const TripSettings(arrival: (30.0, 120.0)));
    await c.planRoute();
    expect(c.plan!.start, (30.0, 120.0));
    expect(c.plan!.warnings, contains(PlanWarning.startAirport));
  });

  test('placesInProvince: yerler (GCJ-02) WGS-84 eyalet sınırına göre sayılır', () async {
    const r = ChinaRegions(outline: [], provinces: [
      Province(name: 'Zhejiang', label: (30.0, 120.0), area: 1, rings: [
        [(29.0, 119.0), (29.0, 121.0), (31.0, 121.0), (31.0, 119.0), (29.0, 119.0)]
      ]),
    ]);
    final c = AppController(
        client: FakeClient(), location: FakeLocation(null), reachability: () async => false, regionsLoader: () async => r);
    await c.load();
    await c.loadRegions();
    await c.addPlace(p('A', 30.2));
    await c.addPlace(const Place(id: 'X', name: 'X', lat: 40.0, lng: 116.0));
    expect(c.placesInProvince('Zhejiang').map((p) => p.id), ['A']);
    expect(c.placesInProvince('Yok'), isEmpty);
  });

  test('locateMe: telefonun konumu saklanır', () async {
    final c = AppController(client: FakeClient(), location: FakeLocation((30.0, 120.0)), reachability: () async => false);
    await c.load();
    expect(c.myLocation, isNull);
    expect(await c.locateMe(), (30.0, 120.0));
    expect(c.myLocation, (30.0, 120.0));
  });

  group('elle başlangıç', () {
    test('seçilince konum istenmez, rota oradan başlar; kalıcı; GPS ile geri döner', () async {
      final loc = CountingLocation((30.0, 120.0));
      final c = AppController(client: FakeClient(), location: loc, reachability: () async => false);
      await c.load();
      await c.addPlace(p('A', 30.2));
      await c.addPlace(p('B', 30.6));
      await c.planRoute();
      expect(loc.calls, 1);
      await c.setManualStart((30.5, 120.0), 'Ofis');
      expect(c.plan, isNull); // başlangıç değişti
      await c.planRoute();
      expect(loc.calls, 1); // konum istenmedi
      expect(c.plan!.start, (30.5, 120.0));
      expect(c.plan!.warnings, isNot(contains(PlanWarning.noLocation)));
      expect(c.plan!.warnings, isNot(contains(PlanWarning.startAirport)));
      final again = AppController(client: FakeClient(), location: loc, reachability: () async => false);
      await again.load();
      expect(again.trip.manualStart, (30.5, 120.0));
      expect(again.trip.manualStartName, 'Ofis');
      await c.clearManualStart();
      await c.planRoute();
      expect(loc.calls, 2);
      expect(c.plan!.start, (30.0, 120.0));
    });

    test('listeden başlangıç seçilen yer durak olarak tekrar gelmez', () async {
      final c = AppController(client: FakeClient(), location: FakeLocation(null), reachability: () async => false);
      await c.load();
      await c.addPlace(p('A', 30.2));
      await c.addPlace(p('B', 30.6));
      await c.setManualStart((30.6, 120.0), 'B');
      await c.planRoute();
      final ids = [for (final d in c.plan!.days) for (final s in d.stops) s.placeId];
      expect(ids, ['A']);
    });

    test('elle başlangıç Çin dışında olsa da kullanılır (kullanıcı seçti)', () async {
      final c = AppController(client: FakeClient(), location: FakeLocation(null), reachability: () async => false);
      await c.load();
      await c.addPlace(p('A', 30.2));
      await c.setManualStart((37.95, 58.38), 'Aşgabat');
      await c.planRoute();
      expect(c.plan!.start, (37.95, 58.38));
    });
  });

  test('Google havalimanı araması: sorguya airport eklenir (yoksa); anahtarsız boş', () async {
    final client = RecordingClient();
    final c = AppController(client: client, location: FakeLocation(null), reachability: () async => false);
    await c.load();
    final r = await c.searchAirportsOnline('Yiwu');
    expect(client.queries.last, 'Yiwu airport');
    expect(r.single.name, 'Yiwu');
    await c.searchAirportsOnline('Baiyun Airport');
    expect(client.queries.last, 'Baiyun Airport');
    await c.searchAirportsOnline('义乌机场');
    expect(client.queries.last, '义乌机场');
    final none = AppController(apiKey: '', location: FakeLocation(null), reachability: () async => false);
    await none.load();
    expect(await none.searchAirportsOnline('Yiwu'), isEmpty);
  });
}

class RecordingClient extends FakeClient {
  final queries = <String>[];
  @override
  Future<List<PlaceCandidate>> searchText(String q) async {
    queries.add(q);
    return super.searchText(q);
  }
}
