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

/// Klavyeyi kapatıp görünür yapar ve dokunur.
Future<void> tapKey(WidgetTester t, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

/// Haritadan A yerinin detayını, oradan yer soruları ekranını açar.
Future<void> openPlaceQa(WidgetTester t, AppController c) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('sheet-open')));
  await t.pumpAndSettle();
  await t.tap(find.text('Bazar A'));
  await t.pumpAndSettle();
  await tapKey(t, 'place-qa');
}

Future<QuestionTemplate> lib(AppController c, String title) async =>
    (await c.qa.createTemplate(title: title, type: AnswerType.yesNo))!;

void main() {
  testWidgets('yer detayında Soraglar kartı; boş yer: kendiliğinden soru yok; kitaphanadan seçilir', (t) async {
    final c = await controller();
    final a = await lib(c, 'Sertifikat barmy?');
    final b = await lib(c, 'Nusga berýärlermi?');
    await openPlaceQa(t, c);
    expect(find.byKey(const ValueKey('lq-empty')), findsOneWidget);
    await tapKey(t, 'lq-pick');
    await t.tap(find.byKey(ValueKey('lq-pick-${b.id}')));
    await t.tap(find.byKey(ValueKey('lq-pick-${a.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lq-pick-add')));
    await t.pumpAndSettle();
    expect(c.qa.questionsFor('A').map((q) => q.title), ['Nusga berýärlermi?', 'Sertifikat barmy?']);
    expect(find.byKey(ValueKey('lq-row-${a.id}')), findsOneWidget);
    expect(find.byKey(const ValueKey('lq-empty')), findsNothing);
    await tapKey(t, 'lq-pick');
    expect(find.byKey(ValueKey('lq-pick-${a.id}')), findsNothing); // zaten atanmış
  });

  testWidgets('yalnız bu yer için yeni soru: yerde görünür, kitaphanede görünmez', (t) async {
    final c = await controller();
    await openPlaceQa(t, c);
    await tapKey(t, 'lq-new');
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Bu bazaryň iş wagty?');
    await tapKey(t, 'qe-type-shortText');
    await tapKey(t, 'qe-save');
    final q = c.qa.questionsFor('A').single;
    expect(q.title, 'Bu bazaryň iş wagty?');
    expect(q.inLibrary, isFalse);
    expect(c.qa.libraryQuestions, isEmpty);
    expect(find.byKey(ValueKey('lq-only-${q.id}')), findsOneWidget);
  });

  testWidgets('yalnız bu yer için düzenle kopyalar; kaldır yalnız bu yerden siler', (t) async {
    final c = await controller();
    final a = await lib(c, 'Umumy sorag');
    await c.qa.assign('A', [a.id]);
    await c.qa.assign('B', [a.id]);
    await openPlaceQa(t, c);
    await tapKey(t, 'lq-menu-${a.id}');
    await t.tap(find.byKey(const ValueKey('lq-edit-only')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Diňe A üçin');
    await tapKey(t, 'qe-save');
    expect(c.qa.questionsFor('A').single.title, 'Diňe A üçin');
    expect(c.qa.questionsFor('B').single.title, 'Umumy sorag');
    expect(c.qa.templateById(a.id)!.title, 'Umumy sorag');
    final copy = c.qa.questionsFor('A').single;
    await tapKey(t, 'lq-menu-${copy.id}');
    await t.tap(find.byKey(const ValueKey('lq-remove')));
    await t.pumpAndSettle();
    expect(c.qa.questionsFor('A'), hasLength(1)); // ilki tassyklama
    await tapKey(t, 'qa-confirm-delete');
    expect(c.qa.questionsFor('A'), isEmpty);
    expect(c.qa.templateById(a.id)!.active, isTrue);
  });

  testWidgets('duşuşyk başlat ve meýilleşdir; sanaw, ýagdaý, ilerleme; onaylı poz', (t) async {
    final c = await controller();
    final a = await lib(c, 'A');
    final b = await lib(c, 'B');
    await c.qa.assign('A', [a.id, b.id]);
    await openPlaceQa(t, c);
    expect(find.byKey(const ValueKey('lq-no-visits')), findsOneWidget);
    await tapKey(t, 'lq-start');
    await t.enterText(find.byKey(const ValueKey('visit-title')), 'Ilkinji duşuşyk');
    await t.tap(find.byKey(const ValueKey('visit-ok')));
    await t.pumpAndSettle();
    final v = c.qa.visitsFor('A').single;
    expect((v.title, v.status, v.locationName), ('Ilkinji duşuşyk', VisitStatus.inProgress, 'Bazar A'));
    expect(v.questions.map((q) => q.title), ['A', 'B']);
    // başlatılan duşuşyk hemen açılır; geri dönünce listede
    expect(find.byKey(const ValueKey('vs-pos')), findsOneWidget); // görüşme ekranı
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('lq-visit-${v.id}')), findsOneWidget);
    expect(find.text('Dowam edýär'), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);

    await tapKey(t, 'lq-plan');
    await t.tap(find.byKey(const ValueKey('visit-ok')));
    await t.pumpAndSettle();
    final planned = c.qa.visitsFor('A').firstWhere((x) => x.id != v.id);
    expect(planned.status, VisitStatus.planned);
    // meýilleşdirilen duşuşyk açılmaz, liste görünür kalır
    expect(find.byKey(const ValueKey('vs-pos')), findsNothing);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    expect((planned.plannedAt.year, planned.plannedAt.month, planned.plannedAt.day),
        (tomorrow.year, tomorrow.month, tomorrow.day));
    expect(find.text('Meýilleşdirildi'), findsOneWidget);

    await tapKey(t, 'lq-visit-menu-${planned.id}');
    await t.tap(find.byKey(const ValueKey('lq-visit-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('qa-confirm-delete')));
    await t.pumpAndSettle();
    expect(c.qa.visitsFor('A').map((x) => x.id), [v.id]);
  });

  testWidgets('yer soruları tutamaçla sıralanır', (t) async {
    final c = await controller();
    final ids = [
      for (final x in ['A', 'B', 'C']) (await lib(c, x)).id
    ];
    await c.qa.assign('A', ids);
    await openPlaceQa(t, c);
    final grip = find.descendant(
        of: find.byKey(ValueKey('lq-row-${ids[2]}')), matching: find.byType(ReorderableDragStartListener));
    final g = await t.startGesture(t.getCenter(grip));
    await t.pump(const Duration(milliseconds: 100));
    for (var k = 0; k < 10; k++) {
      await g.moveBy(const Offset(0, -40));
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(c.qa.questionsFor('A').map((q) => q.title), ['C', 'A', 'B']);
  });
}
