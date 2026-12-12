import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/leg.dart';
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
  return c;
}

Future<void> openQa(WidgetTester t, AppController c) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('tab-qa')));
  await t.pumpAndSettle();
}

/// Klavyeyi kapatıp (odaklı alan formu geri kaydırmasın) görünür yapar ve dokunur.
Future<void> tapKey(WidgetTester t, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

String idOf(AppController c, String title) => c.qa.libraryQuestions.firstWhere((q) => q.title == title).id;

void main() {
  testWidgets('Soraglar sekmesi: boş kütüphane, hazır soru yok; soru eklenir', (t) async {
    final c = await controller();
    await openQa(t, c);
    expect(find.byKey(const ValueKey('qa-empty')), findsOneWidget);
    await tapKey(t, 'qa-add');
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Zawod öz önümini öndürýärmi?');
    await t.enterText(find.byKey(const ValueKey('qe-desc')), 'Araçy däl');
    await t.enterText(find.byKey(const ValueKey('qe-tags')), 'önüm, zawod');
    await tapKey(t, 'qe-prio-high');
    await tapKey(t, 'qe-required');
    await tapKey(t, 'qe-save');
    final q = c.qa.libraryQuestions.single;
    expect(q.type, AnswerType.yesNo);
    expect(q.description, 'Araçy däl');
    expect(q.tags, ['önüm', 'zawod']);
    expect((q.priority, q.required), (QuestionPriority.high, true));
    expect(find.byKey(ValueKey('qa-row-${q.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('qa-required-${q.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('qa-prio-${q.id}')), findsOneWidget);
  });

  testWidgets('başlıksız ve 2 seçenekten az seçim sorusu kaydedilmez', (t) async {
    final c = await controller();
    await openQa(t, c);
    await tapKey(t, 'qa-add');
    await tapKey(t, 'qe-save');
    expect(find.text('Soragy ýazyň'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Töleg görnüşi');
    await tapKey(t, 'qe-type-multiChoice');
    await t.enterText(find.byKey(const ValueKey('qe-opt-0')), 'Nagt');
    await tapKey(t, 'qe-save');
    expect(find.text('Iň az 2 saýlaw gerek'), findsOneWidget);
    expect(c.qa.libraryQuestions, isEmpty);
    await tapKey(t, 'qe-opt-add');
    await t.enterText(find.byKey(const ValueKey('qe-opt-1')), 'Kart');
    await tapKey(t, 'qe-save');
    final q = c.qa.libraryQuestions.single;
    expect(q.type, AnswerType.multiChoice);
    expect(q.options.map((o) => o.label), ['Nagt', 'Kart']);
  });

  testWidgets('düzenleme: alanlar dolu gelir, seçenek idleri korunur, yeni seçenek eklenir', (t) async {
    final c = await controller();
    final g = (await c.qa.createGroup('Logistika'))!;
    final q =
        (await c.qa.createTemplate(title: 'Ulag', type: AnswerType.singleChoice, options: const ['Deňiz', 'Howa']))!;
    await openQa(t, c);
    await tapKey(t, 'qa-row-${q.id}');
    expect(find.text('Ulag'), findsWidgets);
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Ulag görnüşi');
    await tapKey(t, 'qe-opt-add');
    await t.enterText(find.byKey(const ValueKey('qe-opt-2')), 'Demir ýol');
    await tapKey(t, 'qe-group');
    await t.tap(find.text('Logistika').last);
    await t.pumpAndSettle();
    await tapKey(t, 'qe-save');
    final e = c.qa.templateById(q.id)!;
    expect(e.title, 'Ulag görnüşi');
    expect(e.groupId, g.id);
    expect(e.options.take(2).map((o) => o.id), q.options.map((o) => o.id));
    expect(e.options.last.label, 'Demir ýol');
    expect(e.options.last.id, isNotEmpty);
  });

  testWidgets('arama, grup ve etiket süzgeci', (t) async {
    final c = await controller();
    final g = (await c.qa.createGroup('Hil'))!;
    await c.qa.createTemplate(title: 'Sertifikat barmy?', type: AnswerType.yesNo, groupId: g.id);
    await c.qa.createTemplate(title: 'MOQ näçe?', type: AnswerType.number, tags: const ['baha']);
    await c.qa.createTemplate(title: 'Kepillik möhleti', type: AnswerType.shortText);
    await openQa(t, c);
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'MOQ näçe?')}')), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('qa-search')), 'sertif');
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'Sertifikat barmy?')}')), findsOneWidget);
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'MOQ näçe?')}')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('qa-search')), '');
    await tapKey(t, 'qa-group-${g.id}');
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'Sertifikat barmy?')}')), findsOneWidget);
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'Kepillik möhleti')}')), findsNothing);
    await tapKey(t, 'qa-group-${g.id}');
    await tapKey(t, 'qa-tag-baha');
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'MOQ näçe?')}')), findsOneWidget);
    expect(find.byKey(ValueKey('qa-row-${idOf(c, 'Sertifikat barmy?')}')), findsNothing);
  });

  testWidgets('satır menüsü: kopyala ve onaylı sil', (t) async {
    final c = await controller();
    final q = (await c.qa.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    await openQa(t, c);
    await tapKey(t, 'qa-menu-${q.id}');
    await t.tap(find.byKey(const ValueKey('qa-duplicate')));
    await t.pumpAndSettle();
    expect(c.qa.libraryQuestions, hasLength(2));
    await tapKey(t, 'qa-menu-${q.id}');
    await t.tap(find.byKey(const ValueKey('qa-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('qa-confirm-delete')));
    await t.pumpAndSettle();
    expect(c.qa.libraryQuestions.map((x) => x.id), isNot(contains(q.id)));
    expect(find.byKey(ValueKey('qa-row-${q.id}')), findsNothing);
  });

  testWidgets('topar dolandyryşy: goş, üýtget, onaylı poz', (t) async {
    final c = await controller();
    await openQa(t, c);
    await tapKey(t, 'qa-manage-groups');
    await tapKey(t, 'qa-group-add');
    await t.enterText(find.byKey(const ValueKey('qa-group-name')), 'Önümçilik');
    await tapKey(t, 'qa-group-save');
    final g = c.qa.groups.single;
    expect(g.name, 'Önümçilik');
    await tapKey(t, 'qa-group-edit-${g.id}');
    await t.enterText(find.byKey(const ValueKey('qa-group-name')), 'Zawod');
    await tapKey(t, 'qa-group-save');
    expect(c.qa.groups.single.name, 'Zawod');
    await tapKey(t, 'qa-group-delete-${g.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(c.qa.groups, isEmpty);
  });

  testWidgets('tutamaçla sürükleyip sıralanır; süzgeç açıkken tutamaç yok', (t) async {
    final c = await controller();
    for (final x in ['A', 'B', 'C']) {
      await c.qa.createTemplate(title: x, type: AnswerType.yesNo, tags: x == 'A' ? const ['t'] : const []);
    }
    await openQa(t, c);
    final grip = find.descendant(
        of: find.byKey(ValueKey('qa-row-${idOf(c, 'C')}')), matching: find.byType(ReorderableDragStartListener));
    final g = await t.startGesture(t.getCenter(grip));
    await t.pump(const Duration(milliseconds: 100));
    for (var k = 0; k < 10; k++) {
      await g.moveBy(const Offset(0, -40));
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(c.qa.libraryQuestions.map((q) => q.title), ['C', 'A', 'B']);
    await tapKey(t, 'qa-tag-t');
    expect(find.byType(ReorderableDragStartListener), findsNothing);
  });

  testWidgets('arhiw: pozulan soraglar görünýär, «Dikelt» kitaphana gaýtarýar', (t) async {
    final c = await controller();
    final a = (await c.qa.createTemplate(title: 'Köne sorag', type: AnswerType.yesNo))!;
    await openQa(t, c);
    await tapKey(t, 'qa-archive');
    expect(find.byKey(const ValueKey('qa-archive-empty')), findsOneWidget);
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    await c.qa.archiveTemplate(a.id);
    await tapKey(t, 'qa-archive');
    expect(find.text('Köne sorag'), findsOneWidget);
    await tapKey(t, 'qa-restore-${a.id}');
    expect(c.qa.libraryQuestions.map((x) => x.id), [a.id]);
    expect(find.byKey(const ValueKey('qa-archive-empty')), findsOneWidget);
  });
}
