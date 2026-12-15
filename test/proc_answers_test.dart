import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';

import 'proc_import_test.dart' show Env, setup;
import 'proc_screen_test.dart' show openProc, tapKey;

Future<void> openLine(WidgetTester t, Env e) async {
  await openProc(t, e.c);
  await tapKey(t, 'proc-project-${e.l.projectId}');
  await tapKey(t, 'line-${e.l.id}');
}

Future<void> openAnswers(WidgetTester t, Env e) async {
  await openLine(t, e);
  await tapKey(t, 'line-form');
  await tapKey(t, 'fa-${e.a.id}');
}

Future<void> type(WidgetTester t, String key, String text) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(ValueKey(key)), text);
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('jogaplar elde: san (soragyň ölçegi), tekst, goşmaça sorag, degişli däl, bellik; kartda sanaw',
      (t) async {
    final e = await setup();
    final pc = e.c.procurement;
    final x = (await e.c.qa.createTemplate(title: 'Gurnama girýärmi', type: AnswerType.yesNo))!;
    await pc.addExtras(e.l.id, e.a.id, [x.id]);
    final qs = pc.currentVersion(e.l.id)!.questions;
    final extra = pc.extras(e.l.id, e.a.id).single;
    await openAnswers(t, e);
    expect(find.text('Jogaplar'), findsWidgets);
    expect(find.text('Zhejiang Tuft'), findsOneWidget);
    expect(find.text('t/aý'), findsOneWidget); // ölçeg soragyňky, aýratyn meýdança ýok
    expect(find.byKey(ValueKey('ma-${qs[0].id}-unit')), findsNothing);
    expect(find.text('Goşmaça'), findsOneWidget);

    await type(t, 'ma-${qs[0].id}-number', '450');
    await type(t, 'ma-${qs[1].id}-text', '3 ýyl');
    await tapKey(t, 'ma-${extra.id}-yes');
    await type(t, 'ma-${qs[1].id}-note', ' kontrakt boýunça ');
    var ans = pc.answers(e.l.id, e.a.id, 1);
    expect(ans[qs[0].id]!.value, const NumberValue(450, 't/aý'));
    expect(ans[qs[1].id]!.value, const TextValue('3 ýyl'));
    expect(ans[qs[1].id]!.note, 'kontrakt boýunça');
    expect(ans[extra.id]!.value, const YesNoValue(YesNo.yes));

    await tapKey(t, 'ma-${qs[0].id}-na');
    expect(pc.answers(e.l.id, e.a.id, 1)[qs[0].id]!.notApplicable, isTrue);

    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.text('Jogaplar (1-nji wersiýa): 3 / 3'), findsOneWidget);
  });

  testWidgets('jogaplar: ýapyk taslamada diňe okamak üçin', (t) async {
    final e = await setup();
    final pc = e.c.procurement;
    final q = pc.currentVersion(e.l.id)!.questions.first;
    await pc.setAnswerValue(e.l.id, e.a.id, 1, q.id, const NumberValue(7, 't/aý'));
    await pc.setProjectStatus(e.l.projectId, ProjectStatus.completed);
    await openAnswers(t, e);
    expect(find.text('7'), findsOneWidget);
    expect(find.byKey(ValueKey('ma-${q.id}-na')), findsNothing);
    final field = t.widget<TextField>(find.byKey(ValueKey('ma-${q.id}-note')));
    expect(field.readOnly, isTrue);
  });

  testWidgets('teklipler: goşmak, düzüm we jemi, nädogry san, üýtgetmek, pozmak; teklipli üpjünçi aýrylmaýar',
      (t) async {
    final e = await setup();
    final pc = e.c.procurement;
    await openLine(t, e);
    expect(find.descendant(of: find.byKey(ValueKey('quotes-${e.a.id}')), matching: find.text('Teklipler: 0')),
        findsOneWidget);
    await tapKey(t, 'quotes-${e.a.id}');
    expect(find.textContaining('Häzirlikçe teklip ýok'), findsOneWidget);

    await tapKey(t, 'qt-add');
    expect(find.text('Täze teklip'), findsOneWidget);
    await type(t, 'qt-no', 'Q-1');
    await type(t, 'qt-currency', 'usd');
    await type(t, 'qt-item-equipment', '1 000 000');
    await type(t, 'qt-item-installation', '50 000');
    await type(t, 'qt-item-cur-installation', 'cny');
    expect(find.textContaining('dürli pul birlikleri'), findsOneWidget);
    await type(t, 'qt-total', 'abc');
    await tapKey(t, 'qt-save');
    expect(find.text('Täze teklip'), findsOneWidget); // nädogry jemi: saklanmaýar
    expect(pc.quotes(e.l.id, e.a.id), isEmpty);
    await type(t, 'qt-total', '1 007 000');
    await type(t, 'qt-payment', '30% öňünden');
    await tapKey(t, 'qt-save');

    final q = pc.quotes(e.l.id, e.a.id).single;
    expect(q.number, 'Q-1');
    expect(q.total, const Money(1007000, 'USD'));
    expect(q.items, {
      QuoteItemKind.equipment: const Money(1000000, 'USD'),
      QuoteItemKind.installation: const Money(50000, 'CNY'),
    });
    expect(q.payment, '30% öňünden');
    expect(find.text('Q-1'), findsOneWidget);
    expect(find.textContaining('1 007 000 USD'), findsOneWidget);

    await tapKey(t, 'qt-${q.id}');
    expect(find.text('Teklip'), findsWidgets);
    await type(t, 'qt-item-installation', '');
    await type(t, 'qt-total', '');
    expect(find.text('Düzümiň jemi: 1 000 000 USD'), findsOneWidget);
    await tapKey(t, 'qt-save');
    final q2 = pc.quoteById(q.id)!;
    expect((q2.total, q2.items.length, q2.totalPrice), (null, 1, const Money(1000000, 'USD')));

    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byKey(ValueKey('quotes-${e.a.id}')), matching: find.text('Teklipler: 1')),
        findsOneWidget);
    await tapKey(t, 'cand-menu-${e.a.id}');
    await tapKey(t, 'cand-remove-${e.a.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(find.text('Bu üpjünçiniň bu liniýada teklipleri bar: aýryp bolmaýar.'), findsOneWidget);

    await tapKey(t, 'quotes-${e.a.id}');
    await tapKey(t, 'qt-${q.id}');
    await tapKey(t, 'qt-delete');
    await tapKey(t, 'qa-confirm-delete');
    expect(pc.quotes(e.l.id, e.a.id), isEmpty);
    expect(find.textContaining('Häzirlikçe teklip ýok'), findsOneWidget);
  });

  testWidgets('teklip redaktory rusça', (t) async {
    final e = await setup();
    await e.c.setLocale('ru');
    await openLine(t, e);
    await t.scrollUntilVisible(find.byKey(ValueKey('quotes-${e.b.id}')), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Предложения: 0'), findsNWidgets(2));
    await tapKey(t, 'quotes-${e.a.id}');
    await tapKey(t, 'qt-add');
    for (final s in ['Новое предложение', 'Оборудование', 'Пусконаладка', 'Условия оплаты', 'Действует до']) {
      expect(find.text(s), findsWidgets, reason: s);
    }
  });
}
