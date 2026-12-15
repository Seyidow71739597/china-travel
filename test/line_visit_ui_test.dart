import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'line_visit_test.dart' show env;
import 'proc_screen_test.dart' show controller, openProc, tapKey;

Future<void> openLine(WidgetTester t, AppController c, ProductionLine line) async {
  await openProc(t, c);
  await tapKey(t, 'proc-project-${line.projectId}');
  await tapKey(t, 'line-${line.id}');
}

void main() {
  testWidgets('liniýa: üpjünçi saýlanýar, garalama tassyklanyp duşuşyk açylýar; sanawda görünýär', (t) async {
    final e = await env(publish: false);
    await openLine(t, e.c, e.line);
    await tapKey(t, 'line-visit');
    await tapKey(t, 'lv-sup-${e.s.id}');
    expect(find.byKey(const ValueKey('lv-use-current')), findsNothing); // wersiýa ýok
    await tapKey(t, 'lv-publish');
    expect(e.c.procurement.currentVersion(e.line.id)!.no, 1);
    final v = e.c.qa.visits.single;
    expect(v.proc!.supplierId, e.s.id);
    expect(find.byKey(const ValueKey('vs-pos')), findsOneWidget); // duşuşyk ekrany
    expect(find.text('200 kg/sag diýilýär'), findsOneWidget); // ✗ ölçegi

    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('lv-visit-${v.id}')), findsOneWidget);
    expect(find.text('0/2 · ✓0 ✗0'), findsOneWidget);
  });

  testWidgets('wersiýa we garalama bar: «vN bilen başla»', (t) async {
    final e = await env();
    final x = (await e.c.qa.createTemplate(title: 'Täze', type: AnswerType.shortText))!;
    await e.c.procurement.addToForm(e.line.id, [x.id]); // 2-nji wersiýanyň garalamasy
    await openLine(t, e.c, e.line);
    await tapKey(t, 'line-visit');
    await tapKey(t, 'lv-sup-${e.s.id}');
    await tapKey(t, 'lv-use-current');
    final v = e.c.qa.visits.single;
    expect(v.proc!.versionNo, 1);
    expect(v.questions.length, 2);
  });

  testWidgets('üpjünçi ýok ýa-da soragnama boş: habar, duşuşyk ýok', (t) async {
    final c = await controller();
    final p = (await c.procurement.createProject(name: 'Ot Zawod'))!;
    final line = (await c.procurement.createLine(projectId: p.id, name: 'Ekstruziýa'))!;
    await openLine(t, c, line);
    await tapKey(t, 'line-visit');
    expect(find.text('Ilki liniýa üpjünçi goşuň'), findsOneWidget);
    final s = (await c.procurement.createSupplier(const SupplierDetails(name: 'XST')))!;
    await c.procurement.addCandidate(line.id, s.id);
    await t.pumpAndSettle();
    await tapKey(t, 'line-visit');
    await tapKey(t, 'lv-sup-${s.id}');
    expect(find.text('Soragnamada sorag ýok'), findsOneWidget);
    expect(c.qa.visits, isEmpty);
  });

  testWidgets('tamamla → geçirmek soragy → syn ekrany → soragnama ýazylýar; Soraglarda nyşan', (t) async {
    final e = await env();
    final v = (await e.c.startLineVisit(e.line.id, e.s.id))!;
    await e.c.qa.setAnswer(v.id, v.questions.first.id, const TextValue('220 kg/sag'));
    await openLine(t, e.c, e.line);
    await tapKey(t, 'lv-visit-${v.id}');
    await tapKey(t, 'vs-next');
    await tapKey(t, 'visit-complete');
    expect(find.text('Jogaplary XST soragnamasyna geçireýinmi?'), findsOneWidget);
    await tapKey(t, 'lv-transfer-yes');
    expect(find.text('XST — Ekstruziýa'), findsWidgets); // syn ekrany: çeşme ady
    expect(find.text('Duşuşykda jogapsyz'), findsOneWidget); // faýl ýok: «Faýlda» ýazylmaýar
    expect(find.text('Faýlda jogapsyz'), findsNothing);
    await tapKey(t, 'rv-save');
    final version = e.c.procurement.currentVersion(e.line.id)!;
    expect(e.c.procurement.answers(e.line.id, e.s.id, 1)[version.questions.first.id]!.value,
        const TextValue('220 kg/sag'));
    expect(find.text('1 jogap saklandy'), findsOneWidget);

    // Soraglar → Duşuşyklar: «Satyn alyş · Ekstruziýa»
    while (find.byType(BackButton).evaluate().isNotEmpty) {
      await t.tap(find.byType(BackButton).last);
      await t.pumpAndSettle();
    }
    await tapKey(t, 'tab-qa');
    await tapKey(t, 'qa-tab-visits');
    expect(find.byKey(ValueKey('visit-proc-${v.id}')), findsOneWidget);
    expect(find.text('Satyn alyş · Ekstruziýa'), findsOneWidget);
  });

  testWidgets('gulplanan taslamada «Soragnama geçir» habar berýär', (t) async {
    final e = await env();
    final v = (await e.c.startLineVisit(e.line.id, e.s.id))!;
    await openLine(t, e.c, e.line);
    await tapKey(t, 'lv-visit-${v.id}');
    await e.c.procurement.setProjectStatus(e.line.projectId, ProjectStatus.completed);
    await t.pumpAndSettle();
    await tapKey(t, 'visit-transfer');
    expect(find.text('Jogaplary geçirip bolmaýar: taslama tamamlandy ýa-da arhiwde, ýa-da üpjünçi liniýadan aýryldy'),
        findsOneWidget);
  });
}
