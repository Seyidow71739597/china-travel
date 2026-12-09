import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/home/home_screen.dart';

void main() {
  testWidgets('açılış: ikon + noktalar; hazır olunca ana ekrana geçer', (t) async {
    SharedPreferences.setMockInitialValues({});
    final c = AppController(apiKey: '', reachability: () async => true);
    final ready = Completer<void>();
    await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: TravelApp(ready: ready.future)));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('splash-icon')), findsOneWidget);
    // beyaz zemin; «Hoş geldiňiz», ardından «CHINA» «TRAVEL» kelime kelime
    expect(find.text('Hoş geldiňiz'), findsOneWidget);
    expect(find.text('CHINA'), findsOneWidget);
    expect(find.text('TRAVEL'), findsOneWidget);
    // Material yoksa yazı sarı çift çizgiyle (uyarı stili) çizilir
    final style = DefaultTextStyle.of(t.element(find.text('CHINA'))).style;
    expect(style.decoration, isNot(TextDecoration.underline));
    expect(find.byType(HomeScreen), findsNothing);

    await c.load();
    ready.complete();
    await t.pump();
    expect(find.byType(HomeScreen), findsOneWidget);
    await t.pump(const Duration(seconds: 2)); // uçak kalkar, perde solar
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('splash-icon')), findsNothing);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
