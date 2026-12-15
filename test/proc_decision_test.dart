import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';

import 'proc_answers_test.dart' show openLine, type;
import 'proc_compare_test.dart' show fillData;
import 'proc_import_test.dart' show Env, setup;
import 'proc_screen_test.dart' show tapKey;

/// Baha: A 80, B 40 (bir kriteriý, 100%).
Future<void> scores(Env e) async {
  final pc = e.c.procurement;
  final cr = (await pc.addCriterion(e.l.id, name: 'Hil', weight: 100))!;
  await pc.setScore(e.l.id, cr.id, e.a.id, 4);
  await pc.setScore(e.l.id, cr.id, e.b.id, 2);
}

void main() {
  testWidgets('karar: ýeňiji saýlanýar, tassyklamadan öň jemleme; liniýada görünýär; beýlekiler aýrylmaýar', (t) async {
    final e = await setup();
    await fillData(e);
    await scores(e);
    final pc = e.c.procurement;
    await openLine(t, e);
    expect(find.text('Ýeňiji saýlanmady'), findsOneWidget);
    await tapKey(t, 'line-decision');
    expect(find.textContaining('diňe bir üpjünçi saýlanýar'), findsOneWidget);
    expect(find.textContaining('80.0'), findsOneWidget);

    await tapKey(t, 'dec-review'); // saýlanmady: hiç zat bolmaýar
    expect(find.text('Karary tassyklaň'), findsNothing);
    await tapKey(t, 'dec-pick-${e.a.id}');
    await type(t, 'dec-strengths', 'kuwwat ýokary');
    await type(t, 'dec-weaknesses', 'gymmat');
    await type(t, 'dec-notes', 'iň gowy hil');
    await tapKey(t, 'dec-review');
    expect(find.text('Karary tassyklaň'), findsOneWidget);
    for (final s in [
      'Baha: 80.0',
      'Teklip bahasy: 100 USD',
      'Beýleki üpjünçiler',
      'kuwwat ýokary',
      'gymmat',
      'iň gowy hil'
    ]) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    expect(pc.decisionOf(e.l.id), isNull); // tassyklanmady
    await tapKey(t, 'dec-confirm');
    expect(pc.decisionOf(e.l.id)!.supplierId, e.a.id);
    expect(find.text('Saýlanan: Zhejiang Tuft'), findsOneWidget);

    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.text('Saýlanan: Zhejiang Tuft'), findsOneWidget);
    expect(find.text('Ýeňiji'), findsOneWidget);
    await tapKey(t, 'cand-menu-${e.b.id}');
    await tapKey(t, 'cand-remove-${e.b.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(find.text('Bu liniýa boýunça karar kabul edildi: üpjünçiler aýrylmaýar.'), findsOneWidget);
    expect(pc.candidates(e.l.id).length, 2);
  });

  testWidgets('karar täzeden açylýar: sebäp hökmany; köne karar taryhda', (t) async {
    final e = await setup();
    final pc = e.c.procurement;
    await pc.decide(e.l.id, e.a.id, notes: 'birinji');
    await openLine(t, e);
    await tapKey(t, 'line-decision');
    await tapKey(t, 'dec-reopen');
    await tapKey(t, 'dec-reopen-confirm'); // sebäp ýok
    expect(pc.decisionOf(e.l.id), isNotNull);
    await type(t, 'dec-reopen-reason', 'täze teklip geldi');
    await tapKey(t, 'dec-reopen-confirm');
    expect(pc.decisionOf(e.l.id), isNull);
    expect(find.text('Kararlaryň taryhy'), findsOneWidget);
    expect(find.textContaining('täze teklip geldi'), findsOneWidget);
    expect(find.byKey(ValueKey('dec-pick-${e.b.id}')), findsOneWidget);
  });

  testWidgets('karar rusça; baha tamamlanmadyk duýduryş; ýapyk taslamada saýlanmaýar', (t) async {
    final e = await setup();
    await e.c.setLocale('ru');
    await openLine(t, e);
    await tapKey(t, 'line-decision');
    expect(find.textContaining('Оценка не завершена'), findsOneWidget);
    expect(find.text('Обоснование решения'), findsOneWidget);
    await e.c.procurement.setProjectStatus(e.l.projectId, ProjectStatus.completed);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('dec-review')), findsNothing);
    expect(find.text('Победитель не выбран'), findsOneWidget);
  });
}
