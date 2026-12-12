import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'proc_answers_test.dart' show openAnswers, openLine;
import 'proc_compare_test.dart' show fillData;
import 'proc_import_test.dart' show setup;
import 'proc_screen_test.dart' show openProc, tapKey;

void main() {
  testWidgets('liniýa: Hasabatlar — nusga, karar, Excel, PowerPoint; taýýar penjiresi; Kitaphana', (t) async {
    final e = await setup();
    await fillData(e);
    await openLine(t, e);
    await tapKey(t, 'line-reports');
    for (final k in ['rp-word-template', 'rp-word-decision', 'rp-excel', 'rp-pptx']) {
      expect(find.byKey(ValueKey(k)), findsOneWidget);
    }
    await tapKey(t, 'rp-excel');
    expect(find.textContaining('Faýl taýýar we Kitaphana goşuldy'), findsOneWidget);
    expect(find.byKey(const ValueKey('rp-open')), findsOneWidget);
    expect(find.byKey(const ValueKey('rp-save')), findsOneWidget);
    await tapKey(t, 'rp-close');
    expect(e.c.library.docs.where((d) => d.ext == 'xlsx'), hasLength(1));

    await tapKey(t, 'line-reports');
    await tapKey(t, 'rp-word-template');
    await tapKey(t, 'rp-close');
    await tapKey(t, 'line-reports');
    await tapKey(t, 'rp-pptx');
    await tapKey(t, 'rp-close');
    expect(e.c.library.docs.where((d) => d.ext == 'docx'), hasLength(1));
    expect(e.c.library.docs.where((d) => d.ext == 'pptx'), hasLength(1));
    expect(e.c.procurement.issues(e.l.id, e.a.id), isEmpty); // nusga iberilen hasaplanmaýar
  });

  testWidgets('taslama: Hasabatlar — Excel we PowerPoint (diňe bular)', (t) async {
    final e = await setup();
    await openProc(t, e.c);
    await tapKey(t, 'proc-project-${e.l.projectId}');
    await tapKey(t, 'project-reports');
    expect(find.byKey(const ValueKey('rp-word-template')), findsNothing);
    await tapKey(t, 'rp-pptx');
    await tapKey(t, 'rp-close');
    expect(e.c.library.docs.where((d) => d.ext == 'pptx' && d.originalFileName.contains('Zawod')), hasLength(1));
  });

  testWidgets('jogaplar we teklip ekranlarynda Word hasabaty', (t) async {
    final e = await setup();
    await fillData(e);
    await openAnswers(t, e);
    await tapKey(t, 'ma-word');
    await tapKey(t, 'rp-close');
    expect(
        e.c.library.docs.where((d) => d.ext == 'docx' && d.originalFileName.contains('Zhejiang Tuft')), hasLength(1));

    final q = e.c.procurement.latestQuote(e.l.id, e.a.id)!;
    // jogaplar → soragnama → liniýa
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    nav.pop();
    await t.pumpAndSettle();
    await tapKey(t, 'quotes-${e.a.id}');
    await tapKey(t, 'qt-${q.id}');
    await tapKey(t, 'qt-word');
    await tapKey(t, 'rp-close');
    expect(e.c.library.docs.where((d) => d.ext == 'docx'), hasLength(2));
  });

  testWidgets('täze teklipde Word düwmesi ýok', (t) async {
    final e = await setup();
    await openLine(t, e);
    await tapKey(t, 'quotes-${e.a.id}');
    await tapKey(t, 'qt-add');
    expect(find.byKey(const ValueKey('qt-word')), findsNothing);
  });
}
