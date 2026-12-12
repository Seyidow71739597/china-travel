import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/services/china_regions.dart';
import 'package:travel_planner/ui/theme.dart';
import 'package:travel_planner/ui/map/map_anim.dart';
import 'package:travel_planner/ui/map/map_points.dart';
import 'package:travel_planner/ui/map/osm_map_view.dart';
import 'package:travel_planner/ui/map/region_style.dart';

void _none(Object? _) {}

void main() {
  // Sınır çizim animasyonu ayrı testte; diğer testler bitmiş çizimi görür.
  setUp(() => outlineIntroPlayed = true);

  testWidgets('OSM: verilen başlangıç merkezinde açılır (zıplamadan)', (t) async {
    const gcj = (29.3335, 120.105);
    await t.pumpWidget(const MaterialApp(
      home: SizedBox(
        height: 140,
        child: OsmMapView(
          pins: [MapPin(id: 'A', point: gcj, icon: LucideIcons.store)],
          lines: [],
          onPinTap: _none,
          onLongPress: _none,
          initialCenter: gcj,
          initialZoom: 14,
        ),
      ),
    ));
    final opts = t.widget<FlutterMap>(find.byType(FlutterMap)).options;
    final w = wgsOf(gcj);
    expect(opts.initialCenter.latitude, closeTo(w.$1, 1e-9));
    expect(opts.initialCenter.longitude, closeTo(w.$2, 1e-9));
    expect(opts.initialZoom, 14);
  });

  testWidgets('OSM: Çin örtüsü, lacivert sınır + hale, mavi-gri eyaletler, İngilizce ad; dokununca eyalet adı', (t) async {
    final regions = ChinaRegions.parse('''
{"outline":[[[100,30],[111,30],[111,40],[100,40],[100,30]]],
 "provinces":[
  {"name":"Big","label":[105,35],"area":100,"rings":[[[100,30],[110,30],[110,40],[100,40],[100,30]]]},
  {"name":"Small","label":[105.3,35],"area":10,"rings":[[[110,30],[111,30],[111,40],[110,40],[110,30]]]}
 ]}''');
    final tapped = <String?>[];
    String? selected;
    await t.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => OsmMapView(
          pins: const [],
          lines: const [],
          onPinTap: _none,
          onLongPress: _none,
          initialCenter: (35.0, 105.0),
          initialZoom: 6,
          regions: regions,
          selectedRegion: selected,
          onRegionTap: (name) {
            tapped.add(name);
            setState(() => selected = name);
          },
        ),
      ),
    ));
    await t.pump();
    final mask = t.widget<PolygonLayer>(find.byType(PolygonLayer));
    expect(mask.invertedFill, isNotNull); // Çin'in dışı boyanır, içi açık kalır
    expect(mask.polygons.single.points, hasLength(5));
    final lines = t.widgetList<PolylineLayer>(find.byType(PolylineLayer)).expand((l) => l.polylines).toList();
    // eyaletler ince mavi-gri düz; dış sınır lacivert, eyalet yakınlığında düz, altında açık hale
    expect(lines.where((l) => l.color == kProvinceColor && l.pattern == const StrokePattern.solid()), hasLength(2));
    expect(lines.where((l) => l.color == kOutlineColor && l.pattern == const StrokePattern.solid()), hasLength(1));
    expect(lines.where((l) => l.color == kOutlineHalo && l.strokeWidth > kOutlineWidth), hasLength(1));
    expect(kOutlineColor, const Color(0xFF1E3A8A));
    expect(mask.polygons.single.color, kChinaTint); // Çin'in içi çok hafif mavi
    expect(find.text('Big'), findsOneWidget);
    expect(find.text('Small'), findsNothing); // çakıştığı için gizli
    await t.tapAt(t.getCenter(find.byType(FlutterMap)));
    await t.pump(const Duration(milliseconds: 400));
    expect(tapped, ['Big']);

    // seçilen eyalet ~%6 büyür ve öne çıkar; geri kalanı soluklaşır
    await t.pump(const Duration(milliseconds: 600));
    List<Polygon> highlight() => t
        .widgetList<PolygonLayer>(find.byType(PolygonLayer))
        .expand((l) => l.polygons)
        .where((p) => p.color == kSelectedFill)
        .toList();
    final h = highlight();
    expect(h, hasLength(1));
    final wgsBig = (30.0, 100.0); // Big'in sol alt köşesi, merkez (35,105)
    expect(h.single.points.first.latitude, closeTo(35 + (wgsBig.$1 - 35) * kSelectedScale, 1e-6));
    expect(kSelectedScale, inInclusiveRange(1.05, 1.07));
    final dims = t.widgetList<PolygonLayer>(find.byType(PolygonLayer)).where((l) => l.invertedFill == kSelectedDim);
    expect(dims, hasLength(1));

    // aynı eyalete yeniden dokununca seçim kalkar
    await t.tapAt(t.getCenter(find.byType(FlutterMap)));
    await t.pump(const Duration(milliseconds: 600));
    expect(highlight(), isEmpty);
  });

  testWidgets('OSM: ülke yakınlığında sınır kesikli; şehir yakınlığında İngilizce şehir adları, eyalet adı yok', (t) async {
    final regions = ChinaRegions(
      outline: const [
        [(30.0, 100.0), (30.0, 111.0), (40.0, 111.0), (40.0, 100.0), (30.0, 100.0)],
      ],
      provinces: ChinaRegions.parse('''
{"outline":[],"provinces":[{"name":"Big","label":[105,35],"area":100,"rings":[[[100,30],[110,30],[110,40],[100,40],[100,30]]]}]}''').provinces,
      cities: const [City(name: 'Chengdu', point: (35.0, 105.0), rank: 1)],
    );
    Future<List<Polyline>> show(double zoom) async {
      await t.pumpWidget(MaterialApp(
        home: OsmMapView(
          key: ValueKey(zoom),
          pins: const [],
          lines: const [],
          onPinTap: _none,
          onLongPress: _none,
          initialCenter: (35.0, 105.0),
          initialZoom: zoom,
          regions: regions,
        ),
      ));
      await t.pump();
      return t.widgetList<PolylineLayer>(find.byType(PolylineLayer)).expand((l) => l.polylines).toList();
    }

    final far = await show(3.5);
    expect(far.where((l) => l.color == kOutlineColor && l.pattern != const StrokePattern.solid()), hasLength(1));
    expect(find.text('Chengdu'), findsNothing);

    await show(7.5);
    expect(find.text('Chengdu'), findsOneWidget);
    expect(find.text('Big'), findsNothing);
    expect(t.takeException(), isNull);
  });

  group('4. aşama: animasyonlar', () {
    const square = [(30.0, 100.0), (30.0, 111.0), (40.0, 111.0), (40.0, 100.0), (30.0, 100.0)];
    const regions = ChinaRegions(outline: [square], provinces: [
      Province(name: 'Big', label: (35.0, 105.0), area: 100, rings: [square]),
    ]);

    Widget map({double zoom = 5, List<MapLine> lines = const [], LatLng? me, bool reduce = false}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: OsmMapView(
              pins: const [],
              lines: lines,
              onPinTap: _none,
              onLongPress: _none,
              initialCenter: (35.0, 105.0),
              initialZoom: zoom,
              regions: regions,
              myLocation: me,
            ),
          ),
        );

    List<Polyline> lines(WidgetTester t) =>
        t.widgetList<PolylineLayer>(find.byType(PolylineLayer)).expand((l) => l.polylines).toList();
    int outlinePoints(WidgetTester t) =>
        lines(t).where((l) => l.color == kOutlineColor).fold(0, (n, l) => n + l.points.length);

    testWidgets('Çin sınırı ilk açılışta bir kez çizilir; ikinci açılışta hazır gelir', (t) async {
      outlineIntroPlayed = false;
      await t.pumpWidget(map());
      await t.pump(const Duration(milliseconds: 300));
      expect(outlinePoints(t), lessThan(square.length));
      await t.pumpAndSettle();
      expect(outlinePoints(t), square.length);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(map());
      await t.pump();
      expect(outlinePoints(t), square.length); // tekrar oynamaz
    });

    testWidgets('«Animasyonları azalt» açıkken sınır hemen tam çizilir', (t) async {
      outlineIntroPlayed = false;
      await t.pumpWidget(map(reduce: true));
      await t.pump();
      expect(outlinePoints(t), square.length);
    });

    testWidgets('rota değişince yol baştan çizilir; altında beyaz çizgi', (t) async {
      final route = [for (var i = 0; i < 20; i++) (30.0 + i / 10, 120.0)];
      await t.pumpWidget(map());
      await t.pumpAndSettle();
      await t.pumpWidget(map(lines: [MapLine(route)]));
      await t.pump(const Duration(milliseconds: 300));
      int routePoints() => lines(t).where((l) => l.color == kBlue).fold(0, (n, l) => n + l.points.length);
      expect(routePoints(), inExclusiveRange(1, 20));
      await t.pumpAndSettle();
      expect(routePoints(), 20);
      expect(lines(t).where((l) => l.color == Colors.white && l.points.length == 20), hasLength(1));
    });

    testWidgets('çok yakında (yol yazıları görünürken) eyalet çizgileri gizlenir, ülke sınırı kalır', (t) async {
      await t.pumpWidget(map(zoom: 10));
      await t.pump();
      expect(lines(t).where((l) => l.color == kProvinceColor), isEmpty);
      expect(lines(t).where((l) => l.color == kOutlineColor), isNotEmpty);
    });

    testWidgets('konum bulununca birkaç nabız atar ve durur (sürekli animasyon yok)', (t) async {
      await t.pumpWidget(map(me: (35.0, 105.0)));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('my-location-pulse')), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('my-location-pulse')), findsNothing);
      expect(find.byKey(const ValueKey('my-location-dot')), findsOneWidget);
    });
  });
}
