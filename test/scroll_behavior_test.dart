import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/ui/scroll_behavior.dart';

Widget app(Axis axis) => MaterialApp(
      scrollBehavior: const AppScrollBehavior(),
      home: Scaffold(
        body: ListView(
          scrollDirection: axis,
          children: [for (var i = 0; i < 100; i++) SizedBox(width: 80, height: 80, child: Text('$i'))],
        ),
      ),
    );

void main() {
  testWidgets('telefonda dik sanawda tutup süýşürilýän zolak bar', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await t.pumpWidget(app(Axis.vertical));
    final bar = t.widget<Scrollbar>(find.byType(Scrollbar));
    expect(bar.interactive, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('keseligine sanawda zolak ýok', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await t.pumpWidget(app(Axis.horizontal));
    expect(find.byType(Scrollbar), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
