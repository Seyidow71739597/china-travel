import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/l10n/app_localizations.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/trip.dart';
import 'package:travel_planner/services/china_regions.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/home/plan_timeline.dart';
import 'package:travel_planner/ui/home/route_success.dart';
import 'package:travel_planner/ui/map/map_points.dart';
import 'package:travel_planner/ui/map/osm_map_view.dart';

class FakeLocation implements LocationService {
  FakeLocation(this.value);
  final LatLng? value;
  @override
  Future<LatLng?> current() async => value;
}

Future<AppController> controller({bool online = true}) async {
  SharedPreferences.setMockInitialValues({});
  final c = AppController(
    apiKey: '',
    location: FakeLocation((30.0, 120.0)),
    reachability: () async => online,
    onlineRetryDelay: Duration.zero,
  );
  await c.load();
  await c.markLocationExplained(); // açıklama penceresi setup_test'te
  return c;
}

Future<void> pump(WidgetTester t, AppController c, {bool openSheet = true}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  if (openSheet) {
    // alt panel başta kapalı (yalnız ok sekmesi); panel davranışı ayrı testte
    await t.tap(find.byKey(const ValueKey('sheet-open')));
    await t.pumpAndSettle();
  }
}

void main() {
  testWidgets('anahtarsız: OpenStreetMap haritası, boş liste metni, tk başlık', (t) async {
    final c = await controller();
    await pump(t, c);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    // imza zorunlu ama küçük ve göze batmayan
    final attr = t.widget<Text>(find.text('© OpenStreetMap'));
    expect(attr.style?.fontSize, lessThanOrEqualTo(10));
    // yalnızca Çin: merkez Çin sınırları içinde, en uzak yakınlaştırma 4
    final map = t.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.minZoom, 3); // dar telefonda da Çin'in tamamı sığar
    expect(map.options.cameraConstraint, isA<ContainCameraCenter>());
    expect(find.text('China Travel'), findsWidgets);
    expect(find.textContaining('Entek ýer ýok'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('ana harita Çin sınırlarını çizer; eyalete dokununca adı görünür', (t) async {
    const regions = ChinaRegions(outline: [], provinces: [
      Province(name: 'Zhejiang', label: (29.0, 120.0), area: 10, rings: [
        [(27.0, 118.0), (27.0, 123.0), (31.0, 123.0), (31.0, 118.0), (27.0, 118.0)]
      ]),
    ]);
    SharedPreferences.setMockInitialValues({});
    final c = AppController(
        apiKey: '', location: FakeLocation((30.0, 120.0)), reachability: () async => true,
        regionsLoader: () async => regions);
    await c.load();
    await c.loadRegions();
    await pump(t, c);
    final osm = t.widget<OsmMapView>(find.byType(OsmMapView));
    expect(osm.regions, same(regions));
    osm.onRegionTap!('Zhejiang');
    await t.pumpAndSettle();
    expect(find.text('Zhejiang'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('planla: sıralı satırlar, tk neden metni, Git butonları', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0, category: PlaceCategory.factory));
    await c.addPlace(const Place(id: 'B', name: 'Bazar B', lat: 30.1, lng: 120.0, category: PlaceCategory.bazaar));
    await pump(t, c);
    expect(find.text('2 ýer · 0 baryldy'), findsOneWidget);
    await t.tap(find.text('Rotany hasapla'));
    await t.pumpAndSettle();
    expect(c.plan, isNotNull);
    // dikey çizelge: Siziň ýeriňiz → 1 → 2, aralarda yol bilgisi
    expect(find.text('Siziň ýeriňiz'), findsOneWidget);
    final inTimeline = find.byType(PlanTimeline);
    expect(find.descendant(of: inTimeline, matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: inTimeline, matching: find.text('2')), findsOneWidget);
    expect(find.text('Bazar · Size iň ýakyn'), findsOneWidget);
    expect(find.textContaining('«Bazar B» ýerinden'), findsOneWidget);
    expect(find.descendant(of: inTimeline, matching: find.textContaining(' km · ')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('route-total')), findsOneWidget); // + toplam satırı
    expect(find.textContaining(RegExp(r'\d\d:\d\d')), findsNothing); // saat yok
    expect(find.text('Git'), findsNWidgets(2));
    expect(find.text('Google Maps-da aç'), findsOneWidget);
    expect(find.textContaining('Ugur açary ýok: wagtlar çak bilen'), findsOneWidget);
    // Bazar B önce gelir
    final bazarY = t.getTopLeft(find.text('Bazar B')).dy;
    final fabrikY = t.getTopLeft(find.text('Fabrika A')).dy;
    expect(bazarY, lessThan(fabrikY));
  });

  testWidgets('şäher tertibi: çyzelgede şäher sözbaşy we seneler, uçuş aýagy', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 31.0, lng: 120.0, category: PlaceCategory.factory));
    await c.addPlace(const Place(id: 'B', name: 'Fabrika B', lat: 40.1, lng: 116.4, category: PlaceCategory.factory));
    await c.saveTrip(c.trip.copyWith(
      stages: const [TripStage(name: 'Pekin', point: (39.9, 116.4)), TripStage(name: 'Changzhou', point: (31.8, 119.9))],
      startDate: DateTime(2026, 12, 16),
      endDate: DateTime(2026, 12, 30),
    ));
    await pump(t, c);
    await t.tap(find.text('Rotany hasapla'));
    await t.pumpAndSettle();
    expect(find.text('1 · Pekin · 16.12'), findsOneWidget);
    expect(find.text('2 · Changzhou · 17.12'), findsOneWidget);
    expect(find.textContaining('Uçar · '), findsNWidgets(2));
    expect(t.getTopLeft(find.text('Fabrika B')).dy, lessThan(t.getTopLeft(find.text('Fabrika A')).dy));
  });

  testWidgets('anahtarsız + Google yok: Google Maps için VPN bandı', (t) async {
    final c = await controller(online: false);
    await c.checkOnline();
    await pump(t, c);
    expect(find.text('Google bilen baglanyşyk ýok. Google Maps üçin VPN arkaly birikiň'), findsOneWidget);
  });

  testWidgets('ru dilinde metinler', (t) async {
    final c = await controller();
    await c.setLocale('ru');
    await pump(t, c);
    expect(find.text('Рассчитать маршрут'), findsOneWidget);
  });

  testWidgets('çizelgede ✓ ile Baryldy: Git gizlenir, yeniden hesapta altta kalır', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0, category: PlaceCategory.factory));
    await c.addPlace(const Place(id: 'B', name: 'Bazar B', lat: 30.1, lng: 120.0, category: PlaceCategory.bazaar));
    await pump(t, c);
    await t.tap(find.text('Rotany hasapla'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('visited-B')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('visited-B')));
    await t.pumpAndSettle();
    expect(c.placeById('B')!.visited, isTrue);
    expect(find.text('Git'), findsOneWidget);
    final title = t.widget<Text>(find.text('Bazar B'));
    expect(title.style?.decoration, TextDecoration.lineThrough);
    await c.planRoute(); // buton listede yukarıda kaldı
    await t.pumpAndSettle();
    final inTimeline = find.byType(PlanTimeline);
    expect(find.descendant(of: inTimeline, matching: find.text('Fabrika A')), findsOneWidget);
    expect(find.descendant(of: inTimeline, matching: find.text('Bazar B')), findsNothing);
    expect(find.text('Bazar · Baryldy'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('rota hesaplanınca başarı animasyonu bir kez oynar ve kapanır', (t) async {
    await t.runAsync(preloadRouteSuccess);
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0));
    await pump(t, c);
    await t.tap(find.text('Rotany hasapla'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('route-success')), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route-success')), findsNothing);
    expect(t.takeException(), isNull);
  });

  group('harita bilgi kartı ve bütün rota', () {
    OsmMapView map(WidgetTester t) => t.widget<OsmMapView>(find.byType(OsmMapView));

    testWidgets('işarete dokununca kısa kart; karttan detaya; kapatılır', (t) async {
      final c = await controller();
      await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0, category: PlaceCategory.factory));
      await pump(t, c);
      map(t).onPinTap('A');
      await t.pumpAndSettle();
      final card = find.byKey(const ValueKey('pin-card'));
      expect(card, findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Fabrika A')), findsOneWidget);
      expect(find.byKey(const ValueKey('show-address')), findsNothing); // detay hemen açılmaz
      await t.tap(find.byKey(const ValueKey('pin-card-close')));
      await t.pumpAndSettle();
      expect(card, findsNothing);
      map(t).onPinTap('A');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('pin-card-details')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('show-address')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin-card')), findsNothing);
    });

    testWidgets('planda: kartta sıra ve neden; son durak ayrı işaret', (t) async {
      final c = await controller();
      await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0, category: PlaceCategory.factory));
      await c.addPlace(const Place(id: 'B', name: 'Bazar B', lat: 30.1, lng: 120.0, category: PlaceCategory.bazaar));
      await t.runAsync(c.planRoute); // konum zaman aşımı sayacı gerçek saatte
      await pump(t, c);
      final pins = map(t).pins;
      expect(pins.firstWhere((p) => p.id == '__start').isStart, isTrue);
      expect(pins.firstWhere((p) => p.id == 'A').isEnd, isTrue); // B, A sırası
      expect(pins.firstWhere((p) => p.id == 'B').isEnd, isFalse);
      map(t).onPinTap('B');
      await t.pumpAndSettle();
      final card = find.byKey(const ValueKey('pin-card'));
      expect(find.descendant(of: card, matching: find.textContaining('Size iň ýakyn')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('1')), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('Bütin ugry görkez: iki ve daha çok işaretle görünür, basınca sığdırma isteği', (t) async {
      final c = await controller();
      await c.addPlace(const Place(id: 'A', name: 'A', lat: 30.9, lng: 120.0));
      await pump(t, c, openSheet: false); // kontroller sağ altta; açık panel üstlerini örter
      expect(find.byKey(const ValueKey('fit-all')), findsNothing);
      await c.addPlace(const Place(id: 'B', name: 'B', lat: 30.1, lng: 120.0));
      await t.pumpAndSettle();
      final before = map(t).fitRequest;
      await t.tap(find.byKey(const ValueKey('fit-all')));
      await t.pumpAndSettle();
      expect(map(t).fitRequest, before + 1);
    });
  });

  testWidgets('alt panel kapalı: yalnız ok sekmesi; dokununca açılır, tutamakla kapanır; rota sonrası açık kalır',
      (t) async {
    final c = await controller();
    for (var i = 0; i < 6; i++) {
      await c.addPlace(Place(id: 'P$i', name: 'Yer $i', lat: 30.0 + i / 10, lng: 120.0));
    }
    await pump(t, c, openSheet: false);
    final screen = t.view.physicalSize.height / t.view.devicePixelRatio;
    final tab = find.byKey(const ValueKey('sheet-open'));
    expect(tab, findsOneWidget);
    expect(t.getRect(tab).height, lessThan(48));
    expect(find.text('Rotany hasapla'), findsNothing);
    await t.tap(tab);
    await t.pumpAndSettle();
    expect(tab, findsNothing);
    expect(t.getTopLeft(find.byKey(const ValueKey('sheet-handle'))).dy, lessThan(screen * 0.5));
    expect(find.text('Rotany hasapla'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sheet-handle')));
    await t.pumpAndSettle();
    expect(tab, findsOneWidget);
    expect(find.text('Rotany hasapla'), findsNothing);
    // açıp rota hesapla: panel açık kalır
    await t.tap(tab);
    await t.pumpAndSettle();
    await t.tap(find.text('Rotany hasapla'));
    await t.pumpAndSettle();
    expect(c.plan, isNotNull);
    expect(find.byKey(const ValueKey('sheet-handle')), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const ValueKey('sheet-handle'))).dy, lessThan(screen * 0.5));
  });

  testWidgets('Koordinat bilen goş: koordinat yazılır, sistem sorulur, yer ekleme o noktayla açılır', (t) async {
    final c = await controller();
    await pump(t, c);
    await t.tap(find.byKey(const ValueKey('add-coords')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('coords-text')), '30.25, 120.15');
    await t.tap(find.byKey(const ValueKey('coords-ok')));
    await t.pumpAndSettle();
    await t.tap(find.text('Google Maps (Hytaý)'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('name-field')), 'Ofis');
    await t.tap(find.text('Ýatda sakla'));
    await t.pumpAndSettle();
    expect(c.places.single.name, 'Ofis');
    expect((c.places.single.lat, c.places.single.lng), (30.25, 120.15));
  });

  testWidgets('Başlangyjy üýtget: listeden yer seçilir, rota oradan; Telefonyň ýeri ile geri', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0, category: PlaceCategory.factory));
    await c.addPlace(const Place(id: 'B', name: 'Bazar B', lat: 30.1, lng: 120.0, category: PlaceCategory.bazaar));
    await pump(t, c);
    await t.tap(find.text('Rotany hasapla'));
    await t.pumpAndSettle();
    expect(c.plan!.start, (30.0, 120.0));
    await t.ensureVisible(find.byKey(const ValueKey('start-change')));
    await t.tap(find.byKey(const ValueKey('start-change')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('start-place-A')));
    await t.pumpAndSettle();
    expect(c.trip.manualStart, (30.9, 120.0));
    expect(c.plan, isNotNull); // hemen yeniden hesaplandı
    expect(c.plan!.start, (30.9, 120.0));
    expect(find.descendant(of: find.byType(PlanTimeline), matching: find.text('Fabrika A')), findsWidgets);
    await t.ensureVisible(find.byKey(const ValueKey('start-change')));
    await t.tap(find.byKey(const ValueKey('start-change')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('start-gps')));
    await t.pumpAndSettle();
    expect(c.trip.manualStart, isNull);
    expect(c.plan!.start, (30.0, 120.0));
    expect(find.text('Siziň ýeriňiz'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
  });

  group('2. aşama: eyalet paneli, filtreler, kontroller', () {
    const zhejiang = ChinaRegions(outline: [], provinces: [
      Province(name: 'Zhejiang', label: (29.0, 120.0), area: 10, rings: [
        [(27.0, 118.0), (27.0, 123.0), (31.0, 123.0), (31.0, 118.0), (27.0, 118.0)]
      ]),
    ]);

    Future<AppController> withRegions() async {
      SharedPreferences.setMockInitialValues({});
      final c = AppController(
          apiKey: '', location: FakeLocation((30.0, 120.0)), reachability: () async => true,
          regionsLoader: () async => zhejiang);
      await c.load();
      await c.loadRegions();
      await c.markLocationExplained();
      return c;
    }

    testWidgets('eyalete dokununca panel: İngilizce ad, gerçek yer sayısı, yer listesi, kapat', (t) async {
      final c = await withRegions();
      await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.2, lng: 120.0, category: PlaceCategory.factory));
      await c.addPlace(const Place(id: 'X', name: 'Pekin ofisi', lat: 39.9, lng: 116.4, category: PlaceCategory.office));
      await pump(t, c, openSheet: false);
      t.widget<OsmMapView>(find.byType(OsmMapView)).onRegionTap!('Zhejiang');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('region-card')), findsOneWidget);
      expect(t.widget<OsmMapView>(find.byType(OsmMapView)).selectedRegion, 'Zhejiang');
      expect(find.text('Zhejiang'), findsWidgets);
      expect(find.text('Saklanan ýerler: 1'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('region-show-places')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('region-place-A')), findsOneWidget);
      expect(find.byKey(const ValueKey('region-place-X')), findsNothing);
      await t.tap(find.byKey(const ValueKey('region-card-close')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('region-card')), findsNothing);
      expect(t.widget<OsmMapView>(find.byType(OsmMapView)).selectedRegion, isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('yer yoksa panel bunu söyler (sayı uydurulmaz)', (t) async {
      final c = await withRegions();
      await pump(t, c, openSheet: false);
      t.widget<OsmMapView>(find.byType(OsmMapView)).onRegionTap!('Zhejiang');
      await t.pumpAndSettle();
      expect(find.text('Bu welaýatda saklanan ýer ýok'), findsOneWidget);
      expect(find.byKey(const ValueKey('region-show-places')), findsNothing);
    });

    testWidgets('kategori filtresi: seçilmeyen işaretler soluklaşır, kaybolmaz', (t) async {
      final c = await controller();
      await c.addPlace(const Place(id: 'A', name: 'Fabrika A', lat: 30.9, lng: 120.0, category: PlaceCategory.factory));
      await c.addPlace(const Place(id: 'B', name: 'Bazar B', lat: 30.1, lng: 120.0, category: PlaceCategory.bazaar));
      await pump(t, c, openSheet: false);
      List<MapPin> pins() => t.widget<OsmMapView>(find.byType(OsmMapView)).pins;
      expect(pins().where((p) => p.dimmed), isEmpty);
      await t.tap(find.byKey(const ValueKey('filter-cat-factory')));
      await t.pumpAndSettle();
      expect(pins(), hasLength(2));
      expect(pins().firstWhere((p) => p.id == 'A').dimmed, isFalse);
      expect(pins().firstWhere((p) => p.id == 'B').dimmed, isTrue);
      await t.tap(find.byKey(const ValueKey('filter-cat-factory')));
      await t.pumpAndSettle();
      expect(pins().where((p) => p.dimmed), isEmpty);
    });

    testWidgets('sağ kontroller: Bütin Hytaý ve Meniň ýerim', (t) async {
      final c = await controller();
      await pump(t, c, openSheet: false);
      final before = t.widget<OsmMapView>(find.byType(OsmMapView)).resetRequest;
      await t.tap(find.byKey(const ValueKey('map-reset-china')));
      await t.pump();
      expect(t.widget<OsmMapView>(find.byType(OsmMapView)).resetRequest, before + 1);
      await t.tap(find.byKey(const ValueKey('map-locate')));
      await t.pumpAndSettle();
      final osm = t.widget<OsmMapView>(find.byType(OsmMapView));
      expect(osm.myLocation, (30.0, 120.0));
      expect(osm.focus, (30.0, 120.0));
      // OSM döndürülemez: pusula yok
      expect(find.byKey(const ValueKey('map-compass')), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  group('3. aşama: arama, alt özet, rota toplamı', () {
    const zhejiang = ChinaRegions(outline: [], provinces: [
      Province(name: 'Zhejiang', label: (29.0, 120.0), area: 10, rings: [
        [(27.0, 118.0), (27.0, 123.0), (31.0, 123.0), (31.0, 118.0), (27.0, 118.0)]
      ]),
    ], cities: [
      City(name: 'Hangzhou', point: (30.25, 120.17), rank: 2),
    ]);

    Future<AppController> withRegions() async {
      SharedPreferences.setMockInitialValues({});
      final c = AppController(
          apiKey: '', location: FakeLocation((30.0, 120.0)), reachability: () async => true,
          regionsLoader: () async => zhejiang);
      await c.load();
      await c.loadRegions();
      await c.markLocationExplained();
      return c;
    }

    testWidgets('arama: eyalet seçilir ve panel açılır; şehir yakınlaştırılır; kayıtlı yerin kartı açılır', (t) async {
      final c = await withRegions();
      await c.addPlace(const Place(id: 'A', name: 'Ýiwu bazary', lat: 29.3, lng: 120.07, category: PlaceCategory.bazaar));
      await pump(t, c, openSheet: false);
      OsmMapView osm() => t.widget<OsmMapView>(find.byType(OsmMapView));

      await t.enterText(find.byKey(const ValueKey('map-search')), 'zhej');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('search-hit-province-Zhejiang')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('region-card')), findsOneWidget);
      expect(osm().selectedRegion, 'Zhejiang');
      expect(osm().focusZoom, 6);

      await t.enterText(find.byKey(const ValueKey('map-search')), 'hangzhou');
      await t.pumpAndSettle();
      expect(find.text('Şäher'), findsOneWidget); // sonucun türü tk
      await t.tap(find.byKey(const ValueKey('search-hit-city-Hangzhou')));
      await t.pumpAndSettle();
      expect(osm().focusZoom, 11);
      expect(osm().focus!.$1, closeTo(30.25, 0.01));
      expect(find.byKey(const ValueKey('search-hit-city-Hangzhou')), findsNothing); // sonuçlar kapandı

      await t.enterText(find.byKey(const ValueKey('map-search')), 'yiwu');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('search-hit-place-A')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('pin-card')), findsOneWidget);
      expect(osm().focus, (29.3, 120.07));
      expect(t.takeException(), isNull);
    });

    testWidgets('arama: sonuç yoksa «Hiç zat tapylmady»', (t) async {
      final c = await withRegions();
      await pump(t, c, openSheet: false);
      await t.enterText(find.byKey(const ValueKey('map-search')), 'qqqq');
      await t.pumpAndSettle();
      expect(find.text('Hiç zat tapylmady'), findsOneWidget);
    });

    testWidgets('kapalı alt panel: kalan ve gezilen sayısı + tutamak', (t) async {
      final c = await controller();
      await c.addPlace(const Place(id: 'A', name: 'A', lat: 30.9, lng: 120.0));
      await c.addPlace(const Place(id: 'B', name: 'B', lat: 30.1, lng: 120.0));
      await c.addPlace(const Place(id: 'C', name: 'C', lat: 30.5, lng: 120.0));
      await c.toggleVisited('C');
      await pump(t, c, openSheet: false);
      final tab = find.byKey(const ValueKey('sheet-open'));
      expect(find.descendant(of: tab, matching: find.text('2 galan · 1 baryldy')), findsOneWidget);
      expect(t.getRect(tab).height, lessThan(56));
    });

    testWidgets('açık panel: rota hesaplanınca toplam mesafe ve süre', (t) async {
      final c = await controller();
      await c.addPlace(const Place(id: 'A', name: 'A', lat: 30.9, lng: 120.0));
      await c.addPlace(const Place(id: 'B', name: 'B', lat: 30.1, lng: 120.0));
      await pump(t, c);
      expect(find.byKey(const ValueKey('route-total')), findsNothing);
      await t.tap(find.text('Rotany hasapla'));
      await t.pumpAndSettle();
      final total = t.widget<Text>(find.byKey(const ValueKey('route-total')));
      expect(total.data, startsWith('Ugur: ≈'));
      expect(total.data, contains(' km · '));
    });

    test('harita türü etiketleri: tk Adaty/Sputnik, ru Карта/Спутник', () async {
      final tk = await AppLocalizations.delegate.load(const Locale('tk'));
      final ru = await AppLocalizations.delegate.load(const Locale('ru'));
      expect((tk.mapNormal, tk.mapSatellite), ('Adaty', 'Sputnik'));
      expect((ru.mapNormal, ru.mapSatellite), ('Карта', 'Спутник'));
    });
  });

  testWidgets('web: haritanın üstündeki kutular tıklamayı haritaya geçirmez (PointerInterceptor)', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'A', name: 'A', lat: 30.9, lng: 120.0));
    await pump(t, c, openSheet: false);
    for (final key in ['map-search', 'filter-cat-factory', 'map-locate', 'sheet-open']) {
      final w = find.byKey(ValueKey(key));
      final shielded = find.ancestor(of: w, matching: find.byType(PointerInterceptor)).evaluate().isNotEmpty ||
          find.descendant(of: w, matching: find.byType(PointerInterceptor)).evaluate().isNotEmpty;
      expect(shielded, isTrue, reason: key);
    }
  });

  testWidgets('uygulamaya dönünce bağlantı yeniden denetlenir (VPN sonradan açılınca uyarı kalkar)', (t) async {
    SharedPreferences.setMockInitialValues({});
    var vpn = false;
    final c = AppController(
        apiKey: '',
        location: FakeLocation((30.0, 120.0)),
        reachability: () async => vpn,
        onlineRetryDelay: Duration.zero);
    await c.load();
    await c.markLocationExplained();
    await c.checkOnline();
    await pump(t, c, openSheet: false);
    expect(c.online, isFalse);
    vpn = true;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(c.online, isTrue);
  });
}
