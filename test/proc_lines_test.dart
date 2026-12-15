import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/ui/labels.dart';

import 'proc_screen_test.dart' show controller, openProc, tapKey;

void main() {
  test('tutar: ýazmak we okamak', () {
    expect([formatAmount(1200000), formatAmount(1500.5), formatAmount(999), formatAmount(0.25)],
        ['1 200 000', '1 500,50', '999', '0,25']);
    expect([parseAmount(' '), parseAmount('1 200 000'), parseAmount('1,200,000.5'), parseAmount('1500,5')],
        [null, 1200000.0, 1200000.5, 1500.5]);
    expect(parseAmount('abc')!.isNaN, isTrue);
  });

  testWidgets('taslamada liniýa goşulýar; liniýa ekranynda maglumatlar görünýär', (t) async {
    final c = await controller();
    final p = (await c.procurement.createProject(name: 'Zawod'))!;
    await openProc(t, c);
    await tapKey(t, 'proc-project-${p.id}');
    expect(find.text('Entek liniýa ýok'), findsOneWidget);

    await tapKey(t, 'proj-add-line');
    await tapKey(t, 'le-save'); // ady boş
    expect(c.procurement.lines(p.id), isEmpty);
    await t.enterText(find.byKey(const ValueKey('le-name')), 'Ýüplik liniýasy');
    await t.enterText(find.byKey(const ValueKey('le-req')), '6 m ini');
    await t.enterText(find.byKey(const ValueKey('le-capacity')), '500 t/aý');
    await t.enterText(find.byKey(const ValueKey('le-budget')), '1200000');
    await t.enterText(find.byKey(const ValueKey('le-currency')), 'usd');
    await tapKey(t, 'le-save');
    final l = c.procurement.lines(p.id).single;
    expect((l.name, l.requirements, l.capacity, l.budget, l.currency),
        ('Ýüplik liniýasy', '6 m ini', '500 t/aý', 1200000.0, 'USD'));

    await tapKey(t, 'line-${l.id}');
    expect(find.text('6 m ini'), findsOneWidget);
    expect(find.text('1 200 000 USD'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Bu liniýada entek üpjünçi ýok'), 200,
        scrollable: find.byType(Scrollable).first); // «Duşuşyk» kartoçkasy sanawy uzaltdy
    expect(find.text('Bu liniýada entek üpjünçi ýok'), findsOneWidget);

    await tapKey(t, 'line-edit');
    await t.enterText(find.byKey(const ValueKey('le-budget')), '');
    await tapKey(t, 'le-save');
    expect(c.procurement.lineById(l.id)!.budget, isNull);
  });

  testWidgets('liniýa: täze üpjünçi goşulýar; şol üpjünçi beýleki liniýa goşulmaýar (düşündiriş)', (t) async {
    final c = await controller();
    final pc = c.procurement;
    final p = (await pc.createProject(name: 'Zawod'))!;
    final l1 = (await pc.createLine(projectId: p.id, name: 'Ýüplik'))!;
    final l2 = (await pc.createLine(projectId: p.id, name: 'Tafting'))!;
    await openProc(t, c);
    await tapKey(t, 'proc-project-${p.id}');
    await tapKey(t, 'line-${l1.id}');

    await tapKey(t, 'line-add-supplier');
    await tapKey(t, 'sp-new');
    await t.enterText(find.byKey(const ValueKey('se-name')), 'Zhejiang Tuft');
    await t.enterText(find.byKey(const ValueKey('se-name-zh')), '浙江簇绒');
    await tapKey(t, 'se-save');
    final s = pc.suppliers.single;
    expect(s.details.nameZh, '浙江簇绒');
    expect(pc.candidates(l1.id).map((x) => x.id), [s.id]);
    expect(find.byKey(ValueKey('cand-${s.id}')), findsOneWidget);

    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    await tapKey(t, 'line-${l2.id}');
    await tapKey(t, 'line-add-supplier');
    expect(find.text('Eýýäm liniýada: Ýüplik'), findsOneWidget);
    await tapKey(t, 'sp-${s.id}');
    expect(find.textContaining('eýýäm «Ýüplik» liniýasynda'), findsOneWidget);
    expect(pc.candidates(l2.id), isEmpty);
    expect(pc.suppliers.length, 1);
    await tapKey(t, 'sp-ok');

    // birinji liniýadan aýyrmak
    await t.tapAt(const Offset(10, 10)); // sheet ýapylýar
    await t.pumpAndSettle();
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    await tapKey(t, 'line-${l1.id}');
    await tapKey(t, 'cand-menu-${s.id}');
    await tapKey(t, 'cand-remove-${s.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(pc.candidates(l1.id), isEmpty);
    expect(pc.supplierById(s.id), isNotNull);
  });

  testWidgets('tamamlanan taslamada üpjünçiler üýtgemeýär; liniýa arhiwlenýär we pozulýar', (t) async {
    final c = await controller();
    final pc = c.procurement;
    final p = (await pc.createProject(name: 'Zawod'))!;
    final l = (await pc.createLine(projectId: p.id, name: 'Ýüplik'))!;
    final s = (await pc.createSupplier(const SupplierDetails(name: 'A')))!;
    await pc.addCandidate(l.id, s.id);
    await pc.setProjectStatus(p.id, ProjectStatus.completed);
    await openProc(t, c);
    await tapKey(t, 'proc-project-${p.id}');
    await tapKey(t, 'line-${l.id}');
    expect(find.textContaining('Taslama tamamlandy ýa-da arhiwde'), findsOneWidget);
    expect(find.byKey(const ValueKey('line-add-supplier')), findsNothing);
    expect(find.byKey(ValueKey('cand-menu-${s.id}')), findsNothing);
    await pc.setProjectStatus(p.id, ProjectStatus.evaluation);
    await t.pumpAndSettle();

    await tapKey(t, 'line-menu');
    await tapKey(t, 'line-archive');
    expect(pc.lineById(l.id)!.archived, isTrue);
    expect(find.text('Bu liniýa arhiwde'), findsOneWidget);
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('line-${l.id}')), findsNothing);
    await tapKey(t, 'proj-lines-archived');
    await tapKey(t, 'line-${l.id}');
    await tapKey(t, 'line-menu');
    await tapKey(t, 'line-delete');
    expect(find.textContaining('Üpjünçiler bu liniýadan aýrylar (1)'), findsOneWidget);
    await tapKey(t, 'qa-confirm-delete');
    expect(pc.lineById(l.id), isNull);
    expect(pc.supplierById(s.id), isNotNull);
    expect(find.byKey(ValueKey('proc-project-${p.id}')), findsNothing); // taslama ekranyna dolandy
    expect(find.text('Entek liniýa ýok'), findsOneWidget);
  });

  testWidgets('üpjünçiler sanawy: goşmak, gözleg, ulanylýan pozulmaýar, arhiw', (t) async {
    final c = await controller();
    final pc = c.procurement;
    final p = (await pc.createProject(name: 'Zawod'))!;
    final l = (await pc.createLine(projectId: p.id, name: 'Ýüplik'))!;
    final a = (await pc.createSupplier(const SupplierDetails(name: 'Anhui Yarn')))!;
    await pc.addCandidate(l.id, a.id);
    await openProc(t, c);
    await tapKey(t, 'proc-suppliers');

    await tapKey(t, 'sup-add');
    await t.enterText(find.byKey(const ValueKey('se-name')), 'Zhejiang Tuft');
    await t.enterText(find.byKey(const ValueKey('se-city')), 'Hangzhou');
    await t.enterText(find.byKey(const ValueKey('se-contact')), 'Li Wei');
    await tapKey(t, 'se-save');
    final z = pc.suppliers.firstWhere((s) => s.details.name == 'Zhejiang Tuft');
    expect((z.details.city, z.details.contactPerson), ('Hangzhou', 'Li Wei'));
    expect(find.byKey(ValueKey('sup-${z.id}')), findsOneWidget);

    await t.enterText(find.byKey(const ValueKey('sup-search')), 'anhui');
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('sup-${z.id}')), findsNothing);
    expect(find.byKey(ValueKey('sup-${a.id}')), findsOneWidget);

    await tapKey(t, 'sup-${a.id}');
    expect(find.text('Zawod — Ýüplik'), findsOneWidget);
    await tapKey(t, 'se-delete');
    expect(find.textContaining('pozup bolmaýar'), findsOneWidget);
    expect(pc.supplierById(a.id), isNotNull);
    await t.tap(find.byType(TextButton).last);
    await t.pumpAndSettle();
    await tapKey(t, 'se-archive');
    expect(pc.supplierById(a.id)!.archived, isTrue);
    await t.enterText(find.byKey(const ValueKey('sup-search')), '');
    await tapKey(t, 'sup-filter-archived');
    expect(find.byKey(ValueKey('sup-${a.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('sup-${z.id}')), findsNothing);

    await tapKey(t, 'sup-filter-active');
    await tapKey(t, 'sup-${z.id}');
    await tapKey(t, 'se-delete');
    await tapKey(t, 'qa-confirm-delete');
    expect(pc.supplierById(z.id), isNull);
  });
}
