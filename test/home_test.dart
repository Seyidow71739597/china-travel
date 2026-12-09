import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/home/plan_timeline.dart';
import 'package:travel_planner/ui/home/route_success.dart';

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
  );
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
    expect(map.options.minZoom, 4);
    expect(map.options.cameraConstraint, isA<ContainCameraCenter>());
    expect(find.text('China Travel'), findsWidgets);
    expect(find.textContaining('Entek ýer ýok'), findsOneWidget);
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
    expect(find.textContaining(' km · '), findsNWidgets(2));
    expect(find.textContaining(RegExp(r'\d\d:\d\d')), findsNothing); // saat yok
    expect(find.text('Git'), findsNWidgets(2));
    expect(find.text('Google Maps-da aç'), findsOneWidget);
    expect(find.textContaining('Google açary ýok: wagtlar çak bilen'), findsOneWidget);
    // Bazar B önce gelir
    final bazarY = t.getTopLeft(find.text('Bazar B')).dy;
    final fabrikY = t.getTopLeft(find.text('Fabrika A')).dy;
    expect(bazarY, lessThan(fabrikY));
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
}
