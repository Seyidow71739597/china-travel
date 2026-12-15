import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';

class FakeLocation implements LocationService {
  @override
  Future<LatLng?> current() async => null;
}

class FakePhotos implements PhotoService {
  final deleted = <String>[];
  @override
  Future<List<String>> pick(PhotoSource source) async => ['/p/logo.png'];
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

Future<AppController> controller() async {
  SharedPreferences.setMockInitialValues({});
  final c = AppController(
      apiKey: '', location: FakeLocation(), reachability: () async => true, photos: FakePhotos());
  await c.load();
  return c;
}

Future<void> openProc(WidgetTester t, AppController c) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('tab-proc')));
  await t.pumpAndSettle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Satyn alyş sekmesi: boş liste; taslama goşulýar (belgi teklip edilýär, möhlet saýlanýar)', (t) async {
    final c = await controller();
    await openProc(t, c);
    expect(find.byKey(const ValueKey('proc-empty')), findsOneWidget);
    await tapKey(t, 'proc-add');
    // ady boş: ýatda saklanmaýar
    await tapKey(t, 'pe-save');
    expect(c.procurement.projects, isEmpty);
    final year = DateTime.now().year;
    expect(find.text('PRJ-$year-001'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('pe-name')), 'Futbol örtgisi zawody');
    await t.enterText(find.byKey(const ValueKey('pe-desc')), 'Emeli ot');
    await tapKey(t, 'pe-deadline');
    final ok = MaterialLocalizations.of(t.element(find.byType(DatePickerDialog))).okButtonLabel;
    await t.tap(find.text(ok));
    await t.pumpAndSettle();
    await tapKey(t, 'pe-save');
    final p = c.procurement.projects.single;
    expect((p.name, p.description, p.refNo, p.status), ('Futbol örtgisi zawody', 'Emeli ot', 'PRJ-$year-001', ProjectStatus.draft));
    expect(p.deadline, isNotNull);
    expect(find.byKey(ValueKey('proc-project-${p.id}')), findsOneWidget);
    expect(find.text('Garalama'), findsOneWidget);
  });

  testWidgets('taslama: üýtgetmek, ýagdaý, arhiwe geçirmek we täzeden açmak', (t) async {
    final c = await controller();
    final p = (await c.procurement.createProject(name: 'Enjamlar', refNo: 'R-1'))!;
    await openProc(t, c);
    await tapKey(t, 'proc-project-${p.id}');
    expect(find.text('R-1'), findsOneWidget);

    await tapKey(t, 'proj-edit');
    await t.enterText(find.byKey(const ValueKey('pe-name')), 'Oba hojalyk enjamlary');
    await tapKey(t, 'pe-save');
    expect(c.procurement.projectById(p.id)!.name, 'Oba hojalyk enjamlary');
    expect(find.text('Oba hojalyk enjamlary'), findsWidgets);

    await tapKey(t, 'proj-status');
    await t.tap(find.byKey(const ValueKey('proj-status-evaluation')));
    await t.pumpAndSettle();
    expect(c.procurement.projectById(p.id)!.status, ProjectStatus.evaluation);
    expect(find.text('Üpjünçileri bahalandyrmak'), findsOneWidget);

    await tapKey(t, 'proj-archive');
    expect(c.procurement.projectById(p.id)!.status, ProjectStatus.archived);
    await tapKey(t, 'proj-reopen');
    expect(c.procurement.projectById(p.id)!.status, ProjectStatus.evaluation);

    await tapKey(t, 'proj-archive');
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('proc-project-${p.id}')), findsNothing);
    expect(find.byKey(const ValueKey('proc-empty')), findsOneWidget);
    await tapKey(t, 'proc-filter-archived');
    expect(find.byKey(ValueKey('proc-project-${p.id}')), findsOneWidget);
  });

  testWidgets('kompaniýa maglumatlary we logo ýatda saklanýar', (t) async {
    final c = await controller();
    await openProc(t, c);
    await tapKey(t, 'proc-company');
    await t.enterText(find.byKey(const ValueKey('co-name')), 'Zaxo HJ');
    await t.enterText(find.byKey(const ValueKey('co-website')), 'zaxo.tm');
    await t.enterText(find.byKey(const ValueKey('co-email')), 'info@zaxo.tm');
    await tapKey(t, 'co-logo-pick');
    expect(c.procurement.company.logoPath, '/p/logo.png');
    await tapKey(t, 'co-logo-remove');
    await tapKey(t, 'rm-no'); // tassyklanmasa logo galýar
    expect(c.procurement.company.logoPath, '/p/logo.png');
    await tapKey(t, 'co-save');
    final co = c.procurement.company;
    expect((co.name, co.website, co.email), ('Zaxo HJ', 'zaxo.tm', 'info@zaxo.tm'));
    expect(find.byKey(const ValueKey('co-name')), findsNothing); // ekran ýapyldy
  });

  testWidgets('rus dilinde sekme we ýagdaý', (t) async {
    final c = await controller();
    await c.setLocale('ru');
    await c.procurement.createProject(name: 'P');
    await openProc(t, c);
    expect(find.text('Закупки'), findsWidgets);
    expect(find.text('Черновик'), findsOneWidget);
  });
}
