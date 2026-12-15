import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/library_search.dart';

import 'qa_criteria_screen_test.dart' show gid, seed;
import 'qa_overview_test.dart' show controller, openQaSection, tapKey;

void main() {
  test('fold: türkmen we rus harplary ýönekeýleşýär', () {
    expect(fold('Öndürijilik'), 'ondurijilik');
    expect(fold('Ёмкость'), 'емкость');
  });

  testWidgets('iki topar ýapyk başlaýar; topary açmak we «hemmesini aç / ýap»', (t) async {
    final c = await controller();
    await seed(c);
    await openQaSection(t, c, 'qa-tab-visits');
    await tapKey(t, 'qa-free-visit');
    expect(find.text('Öndürijilik'), findsNothing);
    expect(find.text('Tizlik?'), findsNothing);
    expect(find.text('0/2'), findsOneWidget); // saýlanan / jemi

    await tapKey(t, 'qpick-toggle-${gid(c, 'Ekstruziýa')}');
    expect(find.text('Öndürijilik'), findsOneWidget);
    expect(find.text('Tizlik?'), findsNothing);

    await tapKey(t, 'qpick-expand-all');
    expect(find.text('Tizlik?'), findsOneWidget);
    await tapKey(t, 'qpick-expand-all');
    expect(find.text('Öndürijilik'), findsNothing);

    // ýapyk topar hem bütinleý saýlanýar
    await tapKey(t, 'qpick-group-${gid(c, 'Ekstruziýa')}');
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('gözleg her harpda, harp tapawudy hasaba alynmaýar; gabat gelen topar açylýar', (t) async {
    final c = await controller();
    await seed(c);
    await c.qa.createTemplate(title: 'Ёмкость бака', type: AnswerType.shortText);
    await openQaSection(t, c, 'qa-tab-visits');
    await tapKey(t, 'qa-free-visit');
    await t.enterText(find.byKey(const ValueKey('qpick-search')), 'ONDU');
    await t.pumpAndSettle();
    expect(find.text('Öndürijilik'), findsOneWidget);
    expect(find.text('Kepillik'), findsNothing);
    await t.enterText(find.byKey(const ValueKey('qpick-search')), 'емк');
    await t.pumpAndSettle();
    expect(find.text('Ёмкость бака'), findsOneWidget);
  });
}
