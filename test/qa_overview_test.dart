import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';

class FakeLocation implements LocationService {
  @override
  Future<LatLng?> current() async => null;
}

Future<AppController> controller() async {
  SharedPreferences.setMockInitialValues({});
  final c = AppController(apiKey: '', location: FakeLocation(), reachability: () async => true);
  await c.load();
  await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
  await c.addPlace(const Place(id: 'B', name: 'Zawod B', lat: 30.2, lng: 120.1));
  return c;
}

Future<void> tapKey(WidgetTester t, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

/// Soraglar sekmesini açar ve verilen bölüme geçer.
Future<void> openQaSection(WidgetTester t, AppController c, String section) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('tab-qa')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(section)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Duşuşyklar bölümü: bütün ziyaretler yer adıyla; genel arama sonucu ziyareti ve soruyu açar', (t) async {
    final c = await controller();
    final q1 = (await c.qa.createTemplate(title: 'Ulag', type: AnswerType.shortText))!;
    final q2 = (await c.qa.createTemplate(title: 'Sertifikat', type: AnswerType.yesNo))!;
    await c.qa.assign('A', [q1.id, q2.id]);
    await c.qa.assign('B', [q2.id]);
    final va = await c.qa.startVisit('A', 'Bazar A', title: 'Birinji');
    final vb = await c.qa.startVisit('B', 'Zawod B', title: 'Ikinji');
    await c.qa.setNote(va.id, va.questions[1].id, 'Konteýner 40ft gerek');
    await openQaSection(t, c, 'qa-tab-visits');
    expect(find.byKey(ValueKey('qa-visit-${va.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('qa-visit-${vb.id}')), findsOneWidget);
    expect(find.text('Zawod B'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('qa-visit-search')), 'konteýner');
    await t.pumpAndSettle();
    final hit = 'qa-hit-${va.id}-${va.questions[1].id}';
    expect(find.byKey(ValueKey(hit)), findsOneWidget);
    expect(find.byKey(ValueKey('qa-visit-${vb.id}')), findsNothing);
    await tapKey(t, hit);
    expect(find.byKey(ValueKey('vq-highlight-${va.questions[1].id}')), findsOneWidget);
  });

  testWidgets('Garaşylýanlar: tarihe göre sıralı; ýerine ýetirildi işaretlenince listeden çıkar', (t) async {
    final c = await controller();
    final q = (await c.qa.createTemplate(title: 'Katalog', type: AnswerType.yesNo))!;
    final r = (await c.qa.createTemplate(title: 'Baha sanawy', type: AnswerType.yesNo))!;
    await c.qa.assign('A', [q.id, r.id]);
    final v = await c.qa.startVisit('A', 'Bazar A');
    final (a, b) = (v.questions[0].id, v.questions[1].id);
    await c.qa.setFollowUp(v.id, a, on: true, date: () => DateTime(2027, 2, 1), note: 'Email bilen');
    await c.qa.setFollowUp(v.id, b, on: true, date: () => DateTime(2027, 1, 10));
    await openQaSection(t, c, 'qa-tab-followups');
    final ya = t.getTopLeft(find.byKey(ValueKey('qa-follow-$a'))).dy;
    final yb = t.getTopLeft(find.byKey(ValueKey('qa-follow-$b'))).dy;
    expect(yb, lessThan(ya)); // yakın tarih önce
    expect(find.text('Email bilen'), findsOneWidget);
    await tapKey(t, 'qa-follow-done-$b');
    expect(find.byKey(ValueKey('qa-follow-$b')), findsNothing);
    expect(c.qa.answerOf(v.id, b)!.followUpDone, isTrue);
    await tapKey(t, 'qa-follow-$a');
    expect(find.byKey(ValueKey('vq-highlight-$a')), findsOneWidget);
  });

  testWidgets('ziyaret özeti ve aynı yerin iki ziyaretini karşılaştırma', (t) async {
    final c = await controller();
    final q = (await c.qa.createTemplate(title: 'Zawodmy?', type: AnswerType.yesNo))!;
    final m = (await c.qa.createTemplate(title: 'MOQ', type: AnswerType.number))!;
    await c.qa.assign('A', [q.id, m.id]);
    final v1 = await c.qa.startVisit('A', 'Bazar A', title: 'Birinji');
    await c.qa.setAnswer(v1.id, v1.questions[0].id, const YesNoValue(YesNo.no));
    await c.qa.setAnswer(v1.id, v1.questions[1].id, const NumberValue(500, 'PCS'));
    final v2 = await c.qa.startVisit('A', 'Bazar A', title: 'Ikinji');
    await c.qa.setAnswer(v2.id, v2.questions[0].id, const YesNoValue(YesNo.yes));
    await c.qa.setAnswer(v2.id, v2.questions[1].id, const NumberValue(500, 'PCS'));
    await c.qa.setFollowUp(v2.id, v2.questions[1].id, on: true);
    await openQaSection(t, c, 'qa-tab-visits');
    await tapKey(t, 'qa-visit-${v2.id}');
    await tapKey(t, 'vs-menu'); // özet sol panelde
    expect(find.text('Jogaply: 2'), findsOneWidget);
    expect(find.text('Täzeden gerek: 1'), findsOneWidget);
    await t.tapAt(const Offset(350, 400)); // paneli kapat (panelin sağındaki gölgeye)
    await t.pumpAndSettle();
    await tapKey(t, 'visit-compare');
    await t.tap(find.byKey(ValueKey('compare-pick-${v1.id}')));
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('cmp-row-${q.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('cmp-changed-${q.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('cmp-changed-${m.id}')), findsNothing);
    expect(find.text('Hawa'), findsOneWidget);
    expect(find.text('Ýok'), findsOneWidget);
    expect(find.text('500 PCS'), findsNWidgets(2));
  });

  testWidgets('Rusça arayüz: bölümler, duşuşyk ve cevap düğmeleri Rusça', (t) async {
    final c = await controller();
    await c.setLocale('ru');
    final q = (await c.qa.createTemplate(title: 'Q', type: AnswerType.yesNo))!;
    await c.qa.assign('A', [q.id]);
    final v = await c.qa.startVisit('A', 'Bazar A');
    await openQaSection(t, c, 'qa-tab-visits');
    expect(find.text('Вопросы'), findsWidgets);
    expect(find.text('Ожидающие'), findsOneWidget);
    expect(find.text('В процессе'), findsOneWidget);
    await tapKey(t, 'qa-visit-${v.id}');
    expect(find.text('Да'), findsOneWidget);
    expect(find.text('Неприменимо'), findsOneWidget);
    expect(find.text('Завершить визит'), findsOneWidget);
  });

  testWidgets('yeri silinen ziyaret Duşuşyklar bölümünden açılır, cevaplanır', (t) async {
    final c = await controller();
    final q = (await c.qa.createTemplate(title: 'Q', type: AnswerType.yesNo))!;
    await c.qa.assign('B', [q.id]);
    final v = await c.qa.startVisit('B', 'Zawod B');
    await c.removePlace('B');
    await openQaSection(t, c, 'qa-tab-visits');
    expect(find.text('Zawod B'), findsOneWidget);
    await tapKey(t, 'qa-visit-${v.id}');
    await tapKey(t, 'vq-${v.questions.single.id}-yes');
    expect(c.qa.answerOf(v.id, v.questions.single.id)!.status, AnswerStatus.answered);
    await tapKey(t, 'visit-compare');
    expect(find.text('Bu ýerde başga duşuşyk ýok'), findsOneWidget);
  });

  testWidgets('başka yerin duşuşygy bilen deňeşdirme: seçimde yer adı, başlıkta iki yer', (t) async {
    final c = await controller();
    final q = (await c.qa.createTemplate(title: 'Zawodmy?', type: AnswerType.yesNo))!;
    await c.qa.assign('A', [q.id]);
    await c.qa.assign('B', [q.id]);
    final va = await c.qa.startVisit('A', 'Bazar A', title: 'Birinji');
    await c.qa.setAnswer(va.id, va.questions.single.id, const YesNoValue(YesNo.no));
    final vb = await c.qa.startVisit('B', 'Zawod B', title: 'Ikinji');
    await c.qa.setAnswer(vb.id, vb.questions.single.id, const YesNoValue(YesNo.yes));
    await openQaSection(t, c, 'qa-tab-visits');
    await tapKey(t, 'qa-visit-${vb.id}');
    await tapKey(t, 'visit-compare');
    expect(find.text('Bu ýerde başga duşuşyk ýok'), findsOneWidget);
    expect(find.text('Beýleki ýerler'), findsOneWidget);
    final pick = find.byKey(ValueKey('compare-pick-${va.id}'));
    expect(find.descendant(of: pick, matching: find.textContaining('Bazar A')), findsOneWidget);
    await t.tap(pick);
    await t.pumpAndSettle();
    expect(find.textContaining('Bazar A'), findsOneWidget);
    expect(find.textContaining('Zawod B'), findsOneWidget);
    expect(find.byKey(ValueKey('cmp-changed-${q.id}')), findsOneWidget);
  });
}
