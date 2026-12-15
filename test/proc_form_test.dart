import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'proc_screen_test.dart' show controller, openProc, tapKey;

Future<(AppController, ProductionLine)> setup() async {
  final c = await controller();
  final p = (await c.procurement.createProject(name: 'Zawod'))!;
  final l = (await c.procurement.createLine(projectId: p.id, name: 'Ýüplik'))!;
  return (c, l);
}

Future<void> openForm(WidgetTester t, AppController c, ProductionLine l) async {
  await openProc(t, c);
  await tapKey(t, 'proc-project-${l.projectId}');
  await tapKey(t, 'line-${l.id}');
  await tapKey(t, 'line-form');
}

void main() {
  testWidgets('soragnama: kategoriýa we aýry soraglar saýlanýar, hökmany, tassyklamak, täze wersiýa garalamasy',
      (t) async {
    final (c, l) = await setup();
    final g = (await c.qa.createGroup('Önümçilik'))!;
    final a = (await c.qa.createTemplate(title: 'Kuwwaty', type: AnswerType.number, groupId: g.id, unit: 't/aý'))!;
    final b = (await c.qa.createTemplate(title: 'Tizligi', type: AnswerType.number, groupId: g.id))!;
    final x = (await c.qa.createTemplate(title: 'Kepillik', type: AnswerType.shortText))!;
    await openForm(t, c, l);
    expect(find.text('Soragnamada entek sorag ýok'), findsOneWidget);
    expect(find.text('Entek tassyklanan wersiýa ýok'), findsOneWidget);

    await tapKey(t, 'qf-add');
    await tapKey(t, 'qp-group-${g.id}'); // ýapyk topar bütinleý saýlanýar
    expect(find.byKey(ValueKey('qp-${a.id}')), findsNothing);
    await tapKey(t, 'qp-toggle-none');
    await tapKey(t, 'qp-${x.id}');
    expect(find.text('Goş (3)'), findsOneWidget);
    await tapKey(t, 'qp-add');
    final pc = c.procurement;
    expect(pc.formDraft(l.id)!.map((q) => q.sourceId), [a.id, b.id, x.id]);
    expect(find.text('Önümçilik · t/aý'), findsOneWidget);

    await tapKey(t, 'fq-menu-${x.id}');
    await tapKey(t, 'fq-req-${x.id}');
    expect(pc.formDraft(l.id)!.last.required, isTrue);
    await tapKey(t, 'fq-menu-${b.id}');
    await tapKey(t, 'fq-del-${b.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(pc.formDraft(l.id)!.length, 2);

    await tapKey(t, 'qf-publish');
    expect(find.textContaining('1-nji wersiýa tassyklanandan soň'), findsOneWidget);
    await tapKey(t, 'qf-publish-ok');
    expect(pc.currentVersion(l.id)!.no, 1);
    expect(find.textContaining('Hereketdäki wersiýa: 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('qf-publish')), findsNothing);

    // tassyklanandan soň üýtgetmek täze garalama açýar
    await tapKey(t, 'qf-add');
    await tapKey(t, 'qp-expand-all');
    expect(find.text('Eýýäm goşuldy'), findsNWidgets(2));
    await tapKey(t, 'qp-${b.id}');
    await tapKey(t, 'qp-add');
    expect(find.textContaining('2-nji wersiýa — garalama (entek tassyklanmadyk)'), findsOneWidget);
    expect(pc.currentVersion(l.id)!.questions.length, 2);
    await tapKey(t, 'qf-discard');
    expect(pc.formDraft(l.id), isNull);
    expect(find.byKey(ValueKey('fq-${b.id}')), findsNothing);

    await tapKey(t, 'qf-versions');
    await tapKey(t, 'fv-1');
    expect(find.text('Kuwwaty'), findsOneWidget);
    expect(find.text('Kepillik'), findsOneWidget);
    expect(find.byKey(ValueKey('fq-menu-${a.id}')), findsNothing); // diňe okamak üçin
  });

  testWidgets('saýlawdan täze sorag: san görnüşi we ölçeg birligi kitaphana ýazylýar', (t) async {
    final (c, l) = await setup();
    await openForm(t, c, l);
    await tapKey(t, 'qf-add');
    expect(find.text('Soraglar kitaphanasy boş. Täze sorag dörediň.'), findsOneWidget);
    await tapKey(t, 'qp-new');
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Önümçilik kuwwaty');
    expect(find.byKey(const ValueKey('qe-unit')), findsNothing);
    await tapKey(t, 'qe-type-number');
    await t.enterText(find.byKey(const ValueKey('qe-unit')), 't/aý');
    await tapKey(t, 'qe-save');
    final q = c.qa.libraryQuestions.single;
    expect((q.type, q.unit), (AnswerType.number, 't/aý'));
    await tapKey(t, 'qp-${q.id}');
    await tapKey(t, 'qp-add');
    expect(c.procurement.formDraft(l.id)!.single.unit, 't/aý');
  });

  testWidgets('üpjünçä goşmaça sorag; ýapyk taslamada soragnama üýtgemeýär', (t) async {
    final (c, l) = await setup();
    final pc = c.procurement;
    final s = (await pc.createSupplier(const SupplierDetails(name: 'Zhejiang Tuft')))!;
    await pc.addCandidate(l.id, s.id);
    final x = (await c.qa.createTemplate(title: 'Zawody görmek bolarmy?', type: AnswerType.yesNo))!;
    await openForm(t, c, l);
    await tapKey(t, 'fx-add-${s.id}');
    await tapKey(t, 'qp-${x.id}');
    await tapKey(t, 'qp-add');
    expect(pc.extras(l.id, s.id).single.sourceId, x.id);
    expect(pc.formDraft(l.id), isNull);
    final qid = pc.extras(l.id, s.id).single.id;
    await tapKey(t, 'fx-menu-${s.id}-$qid');
    await tapKey(t, 'fx-del-${s.id}-$qid');
    await tapKey(t, 'qa-confirm-delete');
    expect(pc.extras(l.id, s.id), isEmpty);

    await pc.setProjectStatus(l.projectId, ProjectStatus.completed);
    await t.pumpAndSettle();
    expect(find.textContaining('Soragnamany üýtgedip bolmaýar'), findsOneWidget);
    expect(find.byKey(const ValueKey('qf-add')), findsNothing);
    expect(find.byKey(ValueKey('fx-add-${s.id}')), findsNothing);
  });

  testWidgets('rus dilinde soragnama', (t) async {
    final (c, l) = await setup();
    await c.setLocale('ru');
    await openForm(t, c, l);
    expect(find.text('Опросный лист'), findsOneWidget);
    expect(find.text('Утверждённой версии пока нет'), findsOneWidget);
  });
}
