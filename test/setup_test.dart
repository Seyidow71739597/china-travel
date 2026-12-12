import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/trip.dart';
import 'package:travel_planner/services/google_client.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/map/osm_map_view.dart';
import 'package:travel_planner/ui/settings/settings_screen.dart';
import 'package:travel_planner/ui/setup/trip_setup_screen.dart';

class FakeLocation implements LocationService {
  FakeLocation(this.value);
  final LatLng? value;
  @override
  Future<LatLng?> current() async => value;
}

class FakeGoogle extends GoogleClient {
  FakeGoogle() : super(key: 'K');
  @override
  Future<List<PlaceCandidate>> searchText(String q) async =>
      [const PlaceCandidate(name: 'Lishui Airport', address: 'Zhejiang', lat: 28.45, lng: 119.92)];
}

Future<AppController> controller({bool setupDone = false}) async {
  SharedPreferences.setMockInitialValues({});
  final c = AppController(apiKey: '', location: FakeLocation((30.0, 120.0)), reachability: () async => true);
  await c.load();
  await c.addPlace(const Place(id: 'H', name: 'Hotel Yiwu', lat: 29.3, lng: 120.1, category: PlaceCategory.hotel));
  if (setupDone) await c.skipSetup();
  return c;
}

Future<void> pumpApp(WidgetTester t, AppController c, Widget home) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(
    value: c,
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: const [Locale('tk'), Locale('ru')],
      locale: const Locale('tk'),
      home: home,
    ),
  ));
  await t.pumpAndSettle();
}

/// Ekranı açan basit sayfa (kapanınca geri dönülecek yer olsun).
Widget opener() => Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const TripSetupScreen(firstRun: true))),
            child: const Text('open'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('kurulum: havalimanı ara-seç, listeden ilk hedef, Ýatda sakla', (t) async {
    final c = await controller();
    await pumpApp(t, c, opener());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text('Aşgabat halkara howa menzili'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('airport-search')), 'guang');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('airport-CAN')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('arrival-selected')), findsOneWidget);
    expect(find.textContaining('Guangzhou Baiyun'), findsWidgets);

    await t.ensureVisible(find.byKey(const ValueKey('first-from-list')));
    await t.tap(find.byKey(const ValueKey('first-from-list')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('pick-H')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('first-selected')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('setup-save')));
    await t.pumpAndSettle();
    expect(find.byType(TripSetupScreen), findsNothing);
    expect(c.trip.arrivalCode, 'CAN');
    expect(c.trip.firstDestinationId, 'H');
    expect(c.needsSetup, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('kurulum: şäher tertibi (ýerden goş, at, ýokary, poz) we seneler', (t) async {
    final c = await controller();
    await c.addPlace(const Place(id: 'F', name: 'Torchgrass', lat: 40.0, lng: 116.4, category: PlaceCategory.factory));
    await c.saveTrip(c.trip.copyWith(startDate: DateTime(2026, 12, 16), endDate: DateTime(2026, 12, 30)));
    await pumpApp(t, c, opener());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    Future<void> show(String key) async {
      await t.scrollUntilVisible(find.byKey(ValueKey(key)), 200, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
    }

    await show('trip-dates');
    expect(find.text('16.12.2026 – 30.12.2026'), findsOneWidget);

    Future<void> addStage(String placeId, String name) async {
      await show('stage-add');
      await t.tap(find.byKey(const ValueKey('stage-add')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey('stage-pick-$placeId')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('stage-name')), name);
      await t.tap(find.byKey(const ValueKey('stage-name-ok')));
      await t.pumpAndSettle();
    }

    await addStage('H', 'Yiwu');
    await addStage('F', 'Pekin');
    await addStage('H', 'Artykmaç');
    await show('stage-del-2');
    await t.tap(find.byKey(const ValueKey('stage-del-2')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('stage-up-1')));
    await t.pumpAndSettle();
    await show('trip-dates-clear');
    await t.tap(find.byKey(const ValueKey('trip-dates-clear')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('setup-save')));
    await t.pumpAndSettle();
    expect(c.trip.stages.map((s) => (s.name, s.point)), [('Pekin', (40.0, 116.4)), ('Yiwu', (29.3, 120.1))]);
    expect(c.trip.startDate, isNull);
  });

  testWidgets('kurulum: Soňrak bir daha sormaz, hiçbir şey kaydetmez', (t) async {
    final c = await controller();
    await pumpApp(t, c, opener());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('setup-later')));
    await t.pumpAndSettle();
    expect(find.byType(TripSetupScreen), findsNothing);
    expect(c.needsSetup, isFalse);
    expect(c.trip.arrival, isNull);
  });

  testWidgets('kurulum: koordinat bilen goş', (t) async {
    final c = await controller();
    await pumpApp(t, c, opener());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('add-by-coords')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('coords-name')), 'Yiwu Airport');
    await t.enterText(find.byKey(const ValueKey('coords-text')), '29.34, 120.03');
    await t.tap(find.byKey(const ValueKey('coords-ok')));
    await t.pumpAndSettle();
    // koordinat sistemi tahmin: soru gelir
    await t.tap(find.text('Google Maps (Hytaý)'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('setup-save')));
    await t.pumpAndSettle();
    expect(c.trip.arrivalName, 'Yiwu Airport');
    expect(c.trip.arrival, (29.34, 120.03));
    expect(c.trip.arrivalCode, '');
  });

  testWidgets('kurulum: anahtarsızken Google-da gözle yok', (t) async {
    final c = await controller();
    await pumpApp(t, c, opener());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('airport-search')), 'Lishui');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('airport-google')), findsNothing);
  });

  testWidgets('kurulum: Google-da gözle ile listede olmayan havalimanı seçilir', (t) async {
    SharedPreferences.setMockInitialValues({});
    final c = AppController(client: FakeGoogle(), location: FakeLocation(null), reachability: () async => true);
    await c.load();
    await pumpApp(t, c, opener());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('airport-search')), 'Lishui');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('airport-google')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('gairport-0')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('setup-save')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(c.trip.arrivalName, 'Lishui Airport');
    expect(c.trip.arrival, (28.45, 119.92));
    expect(c.trip.arrivalCode, '');
  });

  testWidgets('Ayarlar: Syýahatyň başlangyjy satırı kurulumu açar', (t) async {
    final c = await controller(setupDone: true);
    await pumpApp(t, c, const SettingsScreen());
    expect(find.text('Saýlanmady'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('trip-start')));
    await t.pumpAndSettle();
    expect(find.byType(TripSetupScreen), findsOneWidget);
    // Soňrak burada yalnızca kapatır
    await t.tap(find.byKey(const ValueKey('setup-later')));
    await t.pumpAndSettle();
    expect(find.byType(TripSetupScreen), findsNothing);
  });

  group('ana ekran', () {
    Future<void> pumpHome(WidgetTester t, AppController c) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sheet-open'))); // panel başta kapalı
      await t.pumpAndSettle();
    }

    testWidgets('varış kartı: tahmini yol ≈; Kartada görkez çizgi ve havalimanı işareti', (t) async {
      final c = await controller();
      await c.saveTrip(const TripSettings(arrivalName: 'Hangzhou Xiaoshan', arrivalCode: 'HGH',
          arrival: (30.23, 120.43), firstDestinationId: 'H'));
      await pumpHome(t, c);
      expect(find.byKey(const ValueKey('arrival-card')), findsOneWidget);
      expect(find.textContaining('HGH → Hotel Yiwu'), findsOneWidget);
      expect(find.textContaining('≈'), findsWidgets);
      await t.tap(find.byKey(const ValueKey('arrival-show')));
      await t.pumpAndSettle();
      final map = t.widget<OsmMapView>(find.byType(OsmMapView));
      expect(map.pins.any((p) => p.id == '__airport' && p.point == (30.23, 120.43)), isTrue);
      expect(map.lines, isNotEmpty);
      await c.toggleVisited('H');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('arrival-card')), findsNothing);
    });

    testWidgets('ilk rotada konum açıklaması bir kez gösterilir', (t) async {
      final c = await controller(setupDone: true);
      await pumpHome(t, c);
      await t.tap(find.text('Rotany hasapla'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('location-why')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('location-why-ok')));
      await t.pumpAndSettle();
      expect(c.locationExplained, isTrue);
      expect(c.plan, isNotNull);
      await c.addPlace(const Place(id: 'B', name: 'B', lat: 29.4, lng: 120.2));
      await t.pumpAndSettle();
      await t.tap(find.text('Rotany hasapla'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('location-why')), findsNothing);
    });

    testWidgets('açılıştan sonra kurulum gerekiyorsa ekran kendiliğinden açılır', (t) async {
      final c = await controller();
      await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: TravelApp(ready: Future.value())));
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(TripSetupScreen), findsOneWidget);
    });
  });

  testWidgets('Sazlamalar: zawod saparyny goş (taýýar faýl bar bolsa); faýl ýok bolsa düwme ýok', (t) async {
    const preset = '{"startDate": "2026-12-16", "endDate": "2026-12-30", "arrivalCode": "URC", '
        '"stages": [{"name": "Beijing", "lat": 39.9, "lng": 116.4}], '
        '"places": [{"name": "Torchgrass", "category": "factory", "lat": 40.0, "lng": 116.4}]}';
    final c = await controller(setupDone: true);
    await pumpApp(t, c, DefaultAssetBundle(bundle: _Bundle({kTripPresetAsset: preset}), child: const SettingsScreen()));
    await t.scrollUntilVisible(find.byKey(const ValueKey('preset-add')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const ValueKey('preset-add')));
    await t.pumpAndSettle();
    expect(find.text('1 ýer goşuldy'), findsOneWidget);
    expect(c.places.map((p) => p.name), contains('Torchgrass'));
    expect(c.trip.stages.single.name, 'Beijing');

    await pumpApp(t, c, DefaultAssetBundle(bundle: _Bundle(const {}), child: const SettingsScreen()));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('preset-add')), findsNothing);
  });
}

class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);
  final Map<String, String> files;
  @override
  Future<ByteData> load(String key) async {
    final f = files[key];
    if (f == null) throw FlutterError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(f)));
  }
}
