import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/services/favicon_service.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/category_tile.dart';
import 'package:travel_planner/ui/labels.dart';
import 'package:travel_planner/ui/map/map_points.dart';
import 'package:travel_planner/ui/map/osm_map_view.dart';

import 'library_controller_test.dart' show FakeFiles;
import 'proc_screen_test.dart' show FakeLocation, FakePhotos;
import 'panels_test.dart' show pump;
import 'proc_word_test.dart' show FakeExport;

final _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 7]);
final _png2 = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 9]);

/// host → ikon; listede olmayan site cevap vermez.
FaviconService _favicons(Map<String, Uint8List> icons, {List<String>? seen}) =>
    FaviconService(client: MockClient((r) async {
      seen?.add(r.url.toString());
      final b = icons[r.url.host];
      return r.url.path == '/favicon.ico' && b != null ? http.Response.bytes(b, 200) : http.Response('', 404);
    }));

AppController _controller(FaviconService f, FakeExport ex, [FakeFiles? files]) => AppController(
    apiKey: '',
    location: FakeLocation(),
    reachability: () async => true,
    photos: FakePhotos(),
    export: ex,
    files: files ?? FakeFiles(),
    favicons: f);

const _a = Place(id: 'A', name: 'Zawod', lat: 30, lng: 120, website: 'a.cn');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Place ikon alanları JSON gidiş-dönüş', () {
    final p = Place.fromJson(_a.copyWith(iconPath: '/files/1.png', iconSite: 'a.cn').toJson());
    expect((p.iconPath, p.iconSite), ('/files/1.png', 'a.cn'));
    expect((Place.fromJson(const Place(id: 'B', name: 'B', lat: 1, lng: 2).toJson()).iconPath), '');
  });

  test('siteli yer eklenince ikon indirilir, dosyaya yazılır, yer ikonu bilir', () async {
    final ex = FakeExport();
    final c = _controller(_favicons({'a.cn': _png}), ex);
    await c.load();
    await c.addPlace(_a);
    await c.syncPlaceIcons();
    final p = c.placeById('A')!;
    expect(p.iconSite, 'a.cn');
    expect(ex.written[p.iconPath], _png);
    expect(c.placeIcon('A'), _png);
  });

  test('ikon bir kez indirilir; yeniden açılışta dosyadan okunur', () async {
    final ex = FakeExport();
    final seen = <String>[];
    final c = _controller(_favicons({'a.cn': _png}, seen: seen), ex);
    await c.load();
    await c.addPlace(_a);
    await c.syncPlaceIcons();
    final n = seen.length;
    final c2 = _controller(_favicons({'a.cn': _png}, seen: seen), ex);
    await c2.load();
    await c2.syncPlaceIcons();
    expect(seen.length, n);
    expect(c2.placeIcon('A'), _png);
  });

  test('site değişince yeni ikon; site silinince ikon da silinir', () async {
    final ex = FakeExport();
    final files = FakeFiles();
    final c = _controller(_favicons({'a.cn': _png, 'b.cn': _png2}), ex, files);
    await c.load();
    await c.addPlace(_a);
    await c.syncPlaceIcons();
    final first = c.placeById('A')!.iconPath;
    await c.updatePlace(c.placeById('A')!.copyWith(website: 'b.cn'));
    await c.syncPlaceIcons();
    expect(c.placeIcon('A'), _png2);
    expect(c.placeById('A')!.iconSite, 'b.cn');
    expect(files.deleted, [first]); // eski dosya silindi
    await c.updatePlace(c.placeById('A')!.copyWith(website: ''));
    await c.syncPlaceIcons();
    expect(c.placeIcon('A'), isNull);
    expect((c.placeById('A')!.iconPath, c.placeById('A')!.iconSite), ('', ''));
    expect(files.deleted.length, 2);
  });

  test('ikon bulunamazsa yer ikonsuz kalır, sonraki açılışta yeniden denenir', () async {
    final ex = FakeExport();
    final c = _controller(_favicons({}), ex);
    await c.load();
    await c.addPlace(_a);
    await c.syncPlaceIcons();
    expect(c.placeIcon('A'), isNull);
    expect(c.placeById('A')!.iconSite, '');
    final c2 = _controller(_favicons({'a.cn': _png}), ex);
    await c2.load();
    await c2.syncPlaceIcons();
    expect(c2.placeIcon('A'), _png);
  });

  test('sitesiz yer için istek yapılmaz', () async {
    final seen = <String>[];
    final c = _controller(_favicons({}, seen: seen), FakeExport());
    await c.load();
    await c.addPlace(const Place(id: 'B', name: 'B', lat: 1, lng: 2));
    await c.syncPlaceIcons();
    expect(seen, isEmpty);
  });

  testWidgets('kutucuk: ikon resmi varsa resim, yoksa kategori ikonu', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Column(children: [
      CategoryTile(category: PlaceCategory.factory, image: _png),
      const CategoryTile(category: PlaceCategory.location),
    ])));
    expect(find.byKey(const ValueKey('tile-img')), findsOneWidget);
    expect(find.byIcon(categoryIcon(PlaceCategory.location)), findsOneWidget);
  });

  testWidgets('OSM işareti: resimli yer resimle, numaralı durak numarayla', (t) async {
    await t.pumpWidget(MaterialApp(
        home: OsmMapView(
      pins: [
        MapPin(id: 'A', point: (30, 120), icon: Icons.place, image: _png),
        MapPin(id: 'B', point: (30.1, 120.1), icon: Icons.place, image: _png, label: '2'),
      ],
      lines: const [],
      onLongPress: (_) {},
      onPinTap: (_) {},
    )));
    await t.pump();
    expect(find.byKey(const ValueKey('pin-img-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('pin-img-B')), findsNothing);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('yer listesinde ve haritada site ikonu görünür', (t) async {
    SharedPreferences.setMockInitialValues({});
    final c = _controller(_favicons({'a.cn': _png}), FakeExport());
    await c.load();
    await c.addPlace(_a);
    await c.syncPlaceIcons();
    await pump(t, c);
    expect(find.byKey(const ValueKey('pin-img-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-img')), findsWidgets);
  });
}
