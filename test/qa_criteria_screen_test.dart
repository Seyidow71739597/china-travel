import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/question_import.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'qa_overview_test.dart' show controller, openQaSection, tapKey;

Future<void> seed(AppController c) async {
  await c.qa.importQuestions(groupName: 'Ekstruziýa', type: AnswerType.longText, items: const [
    QuestionImportItem(
        section: 'Liniýa', text: 'Öndürijilik', reject: '«200 kg/sag» diýilýär', accept: 'Ýazmaça kg/sag'),
    QuestionImportItem(section: 'Liniýa', text: 'Kepillik', reject: 'Diňe «1 ýyl»', accept: 'Möhleti we bölekler'),
  ]);
  await c.qa.importQuestions(
      groupName: 'HIL', type: AnswerType.shortText, items: const [QuestionImportItem(section: '', text: 'Tizlik?')]);
}

String gid(AppController c, String name) => c.qa.groups.firstWhere((g) => g.name == name).id;

void main() {
  testWidgets('Täze duşuşyk: topar bütinleý saýlanýar, ady bilen, ýersiz başlaýar', (t) async {
    final c = await controller();
    await seed(c);
    await openQaSection(t, c, 'qa-tab-visits');
    await tapKey(t, 'qa-free-visit');
    expect(find.byKey(const ValueKey('qpick-add')), findsOneWidget);
    await tapKey(t, 'qpick-group-${gid(c, 'Ekstruziýa')}');
    await t.enterText(find.byKey(const ValueKey('qpick-title')), 'XST');
    await tapKey(t, 'qpick-add');
    final v = c.qa.visits.single;
    expect((v.locationId, v.title, v.status), ('', 'XST', VisitStatus.inProgress));
    expect(v.questions.map((q) => q.title).join(','), 'Öndürijilik,Kepillik');
    // görüşme ekranı açıldı: tablo gibi ✗ / ✓ hücreleri
    final q = v.questions.first;
    expect(find.byKey(ValueKey('vq-${q.id}-reject')), findsOneWidget);
    expect(find.text('«200 kg/sag» diýilýär'), findsOneWidget);
    await tapKey(t, 'vq-${q.id}-accept');
    expect(c.qa.answerOf(v.id, q.id)!.verdict, Verdict.accept);
    expect(find.byKey(const ValueKey('visit-verdicts')), findsOneWidget);
    expect(find.text('✓ 1 · ✗ 0'), findsOneWidget);
    await tapKey(t, 'vq-${q.id}-accept'); // ikinji gezek: aýrylýar
    expect(c.qa.answerOf(v.id, q.id)!.verdict, Verdict.none);
    await tapKey(t, 'vq-${q.id}-reject');
    expect(c.qa.answerOf(v.id, q.id)!.verdict, Verdict.reject);
  });

  testWidgets('sorag saýlamak: gözleg we topar belgisi; topar belgisi ikinji gezek aýyrýar', (t) async {
    final c = await controller();
    await seed(c);
    await openQaSection(t, c, 'qa-tab-visits');
    await tapKey(t, 'qa-free-visit');
    final hil = c.qa.libraryQuestions.firstWhere((q) => q.title == 'Tizlik?');
    await t.enterText(find.byKey(const ValueKey('qpick-search')), 'tizlik');
    await t.pumpAndSettle();
    expect(find.text('Öndürijilik'), findsNothing);
    await t.tap(find.byKey(ValueKey('qpick-${hil.id}')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('qpick-search')), '');
    await t.pumpAndSettle();
    final g = 'qpick-group-${gid(c, 'Ekstruziýa')}';
    await tapKey(t, g);
    await tapKey(t, g); // hemmesi saýlanan topar: aýrylýar
    expect(find.text('Başla (1)'), findsOneWidget);
    await tapKey(t, 'qpick-add');
    expect(c.qa.visits.single.questions.single.title, 'Tizlik?');
  });

  testWidgets('sorag düzediji: ✗ we ✓ ölçegleri saklanýar', (t) async {
    final c = await controller();
    await openQaSection(t, c, 'qa-tab-library');
    await tapKey(t, 'qa-add');
    await t.enterText(find.byKey(const ValueKey('qe-title')), 'Binýat');
    await t.enterText(find.byKey(const ValueKey('qe-reject')), 'Çyzgy ýok');
    await t.enterText(find.byKey(const ValueKey('qe-accept')), 'Ölçegli çyzgy');
    await tapKey(t, 'qe-save');
    final q = c.qa.libraryQuestions.single;
    expect((q.reject, q.accept), ('Çyzgy ýok', 'Ölçegli çyzgy'));
  });
}
