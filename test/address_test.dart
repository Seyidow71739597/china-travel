import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/l10n/app_localizations.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/panels/show_address_screen.dart';

const full = Place(
  id: 'A', name: 'ABC', lat: 23.123456, lng: 113.654321, address: 'Baiyun',
  nameEn: 'ABC Factory', nameZh: '广州工厂', addressEn: '12 XX Road', addressZh: '广州市白云区XX路12号');

Widget host(Widget child) => MaterialApp(
      locale: const Locale('tk'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

void main() {
  test('kopyalanacak adres: Çince → İngilizce → genel', () {
    expect(addressToCopy(full), '广州市白云区XX路12号');
    expect(addressToCopy(const Place(id: 'B', name: 'B', lat: 1, lng: 2, address: 'Gen', addressEn: 'En')), 'En');
    expect(addressToCopy(const Place(id: 'B', name: 'B', lat: 1, lng: 2, address: 'Gen')), 'Gen');
  });

  test('koordinat metni', () {
    expect(coordsText(full), '23.12346, 113.65432');
  });

  testWidgets('Adresi görkez: büyük Çince, küçük İngilizce, kopyala', (t) async {
    final copied = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
      return null;
    });
    await t.pumpWidget(host(const ShowAddressScreen(place: full)));
    await t.pumpAndSettle();
    expect(find.text('广州工厂'), findsOneWidget);
    expect(find.text('广州市白云区XX路12号'), findsOneWidget);
    expect(find.text('ABC Factory'), findsOneWidget);
    expect(find.text('12 XX Road'), findsOneWidget);
    expect(t.widget<Text>(find.text('广州工厂')).style!.fontSize!, greaterThanOrEqualTo(32));
    await t.tap(find.byKey(const ValueKey('copy-address')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('copy-coords')));
    await t.pump();
    expect(copied, ['广州市白云区XX路12号', '23.12346, 113.65432']);
    expect(find.text('Göçürildi'), findsWidgets);
  });

  testWidgets('Adresi görkez: yalnızca genel ad ve adres', (t) async {
    await t.pumpWidget(host(const ShowAddressScreen(
        place: Place(id: 'B', name: 'Yiwu bazary', lat: 1, lng: 2, address: 'Futian'))));
    await t.pumpAndSettle();
    expect(find.text('Yiwu bazary'), findsOneWidget);
    expect(find.text('Futian'), findsOneWidget);
  });
}
