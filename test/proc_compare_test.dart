import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';

import 'proc_answers_test.dart' show openLine, type;
import 'proc_import_test.dart' show Env, setup;
import 'proc_screen_test.dart' show tapKey;

/// A: 500 t/aý, «2 ýyl» (bellikli), 100 USD; B: 700 t/aý, ikinji soraga jogap ýok, 1000 CNY.
Future<(FormQuestion, FormQuestion)> fillData(Env e) async {
  final pc = e.c.procurement;
  final qs = pc.currentVersion(e.l.id)!.questions;
  await pc.setAnswerValue(e.l.id, e.a.id, 1, qs[0].id, const NumberValue(500, 't/aý'));
  await pc.setAnswerValue(e.l.id, e.a.id, 1, qs[1].id, const TextValue('2 ýyl'));
  await pc.setAnswerNote(e.l.id, e.a.id, 1, qs[1].id, 'kontrakt boýunça');
  await pc.setAnswerValue(e.l.id, e.b.id, 1, qs[0].id, const NumberValue(700, 't/aý'));
  await pc.saveQuote(QuoteDraft(lineId: e.l.id, supplierId: e.a.id, total: const Money(100, 'USD')));
  await pc.saveQuote(QuoteDraft(lineId: e.l.id, supplierId: e.b.id, total: const Money(1000, 'CNY')));
  return (qs[0], qs[1]);
}

double x(WidgetTester t, String text) => t.getTopLeft(find.text(text).first).dx;

void main() {
  testWidgets('deňeşdirmek: ýanaşyk jogaplar, jogap ýok, süzgüç, san boýunça tertip, öýjügi açmak', (t) async {
    final e = await setup();
    final (cap, war) = await fillData(e);
    await openLine(t, e);
    await tapKey(t, 'line-compare');
    expect(find.text('Deňeşdirmek'), findsWidgets);
    expect(find.text('500 t/aý'), findsOneWidget);
    expect(find.text('700 t/aý'), findsOneWidget);
    expect(find.text('Jogap ýok'), findsOneWidget);
    expect(find.text('Täjirçilik teklibi'), findsOneWidget);
    expect(find.text('100 USD'), findsOneWidget);
    expect(find.text('1 000 CNY'), findsOneWidget);
    expect(find.byKey(const ValueKey('cmp-sort-price')), findsNothing); // kurs ýok: baha tertiplenmeýär

    await tapKey(t, 'cmp-f-missing');
    expect(find.byKey(ValueKey('cmp-cell-${cap.id}-${e.a.id}')), findsNothing);
    expect(find.byKey(ValueKey('cmp-cell-${war.id}-${e.a.id}')), findsOneWidget);
    await tapKey(t, 'cmp-f-all');

    expect(x(t, 'Zhejiang Tuft') < x(t, 'Anhui Yarn'), isTrue);
    await tapKey(t, 'cmp-sort-${cap.id}'); // artýan
    expect(x(t, 'Zhejiang Tuft') < x(t, 'Anhui Yarn'), isTrue);
    await tapKey(t, 'cmp-sort-${cap.id}'); // kemelýän
    expect(x(t, 'Anhui Yarn') < x(t, 'Zhejiang Tuft'), isTrue);

    await tapKey(t, 'cmp-cell-${war.id}-${e.a.id}');
    expect(find.text('kontrakt boýunça'), findsOneWidget);
    await tapKey(t, 'cmp-cell-close');
  });

  testWidgets('pul birligi we kurs: taslamada bellenýär, deňeşdirmede geçirilen baha we tertip', (t) async {
    final e = await setup();
    await fillData(e);
    await openLine(t, e);
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    await tapKey(t, 'project-currency');
    expect(find.text('Pul birligi we kurslar'), findsWidgets);
    await type(t, 'cur-main', 'usd');
    expect(find.byKey(const ValueKey('cur-rate-CNY')), findsOneWidget); // teklipdäki pul birligi
    expect(find.byKey(const ValueKey('cur-rate-USD')), findsNothing);
    await type(t, 'cur-rate-CNY', '0,14');
    await tapKey(t, 'cur-save');
    final p = e.c.procurement.projectById(e.l.projectId)!;
    expect(p.compareCurrency, 'USD');
    expect(p.rates, {'CNY': 0.14});
    expect(find.text('USD · kurslar: 1'), findsOneWidget);

    await tapKey(t, 'line-${e.l.id}');
    await tapKey(t, 'line-compare');
    expect(find.text('Baha, USD'), findsOneWidget);
    expect(find.text('140 USD'), findsOneWidget);
    await tapKey(t, 'cmp-sort-price');
    await tapKey(t, 'cmp-sort-price'); // kemelýän: gymmady öňde
    expect(x(t, 'Anhui Yarn') < x(t, 'Zhejiang Tuft'), isTrue);
  });

  testWidgets('baha bermek: kriteriýler, agram jemi, teklip edilýän ballar, elde bal we düşündiriş, netije', (t) async {
    final e = await setup();
    final (cap, _) = await fillData(e);
    final pc = e.c.procurement;
    await pc.setProjectCurrency(e.l.projectId, 'USD', {'CNY': 0.14});
    await openLine(t, e);
    await tapKey(t, 'line-eval');
    expect(find.textContaining('Kriteriý ýok'), findsOneWidget);

    await tapKey(t, 'ev-add');
    await type(t, 'ev-name', 'Baha');
    await type(t, 'ev-weight', '60');
    await tapKey(t, 'ev-dir-lower');
    await tapKey(t, 'ev-link-price');
    await tapKey(t, 'ev-crit-save');
    expect(find.text('Agramlaryň jemi: 60%'), findsOneWidget);
    expect(find.text('Agramlaryň jemi 100% bolmaly.'), findsOneWidget);

    await tapKey(t, 'ev-add');
    await type(t, 'ev-name', 'Kuwwat');
    await type(t, 'ev-weight', '40');
    await tapKey(t, 'ev-link-q');
    await tapKey(t, 'ev-q');
    await t.tap(find.textContaining(cap.title).last);
    await t.pumpAndSettle();
    await tapKey(t, 'ev-crit-save');
    expect(find.text('Agramlaryň jemi: 100%'), findsOneWidget);
    expect(find.text('Baha bermek tamamlanmady'), findsOneWidget);

    final cs = pc.evaluation(e.l.id).criteria;
    expect((cs[0].linkPrice, cs[0].direction, cs[1].questionId), (true, ScoreDirection.lower, cap.id));
    await tapKey(t, 'ev-auto-${cs[0].id}');
    expect(find.text('2 bal goýuldy. Barlap görüň.'), findsOneWidget);
    await tapKey(t, 'ev-auto-${cs[1].id}');
    final s = pc.evaluation(e.l.id).scores;
    expect((s[cs[0].id]![e.a.id]!.value, s[cs[0].id]![e.b.id]!.value), (5, 1));
    expect((s[cs[1].id]![e.a.id]!.value, s[cs[1].id]![e.b.id]!.value), (1, 5));
    expect(find.text('68.0'), findsOneWidget);
    expect(find.text('52.0'), findsOneWidget);
    expect(find.text('Baha bermek tamamlanmady'), findsNothing);

    await t.pump(const Duration(seconds: 5)); // bildiriş ýapylsyn
    await t.pumpAndSettle();
    await tapKey(t, 'ev-s-${cs[1].id}-${e.b.id}');
    await t.tap(find.text('3').last);
    await t.pumpAndSettle();
    expect(find.text('36.0'), findsOneWidget);
    await tapKey(t, 'ev-n-${cs[1].id}-${e.b.id}');
    await type(t, 'ev-note', 'iki smenada');
    await tapKey(t, 'ev-note-save');
    expect(pc.evaluation(e.l.id).scores[cs[1].id]![e.b.id], const Score(3, 'iki smenada'));

    await tapKey(t, 'ev-scale-10'); // ballar bar: üýtgemeýär
    expect(pc.evaluation(e.l.id).scale, 5);
  });

  testWidgets('baha bermek ýapyk taslamada üýtgedilmeýär; rusça', (t) async {
    final e = await setup();
    await e.c.setLocale('ru');
    await e.c.procurement.addCriterion(e.l.id, name: 'Цена', weight: 100);
    await e.c.procurement.setProjectStatus(e.l.projectId, ProjectStatus.completed);
    await openLine(t, e);
    await tapKey(t, 'line-eval');
    expect(find.text('Критерии'), findsOneWidget);
    expect(find.byKey(const ValueKey('ev-add')), findsNothing);
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    await tapKey(t, 'line-compare');
    expect(find.text('Общие вопросы'), findsOneWidget);
    expect(find.text('Коммерческое предложение'), findsOneWidget);
  });
}
