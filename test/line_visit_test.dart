import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/answer_import.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'proc_screen_test.dart' show controller;

typedef Env = ({AppController c, ProductionLine line, Supplier s, QuestionTemplate a, QuestionTemplate b});

/// Liniýa «Ekstruziýa»: soragnamada A (✗/✓ bilen) we B; üpjünçi XST dalaşgär.
Future<Env> env({bool publish = true}) async {
  final c = await controller();
  final p = (await c.procurement.createProject(name: 'Ot Zawod'))!;
  final line = (await c.procurement.createLine(projectId: p.id, name: 'Ekstruziýa'))!;
  final a = (await c.qa.createTemplate(
      title: 'Öndürijilik', type: AnswerType.longText, reject: '200 kg/sag diýilýär', accept: 'Ýazmaça kg/sag'))!;
  final b = (await c.qa.createTemplate(title: 'Kepillik', type: AnswerType.shortText))!;
  await c.procurement.addToForm(line.id, [a.id, b.id]);
  if (publish) await c.procurement.publishForm(line.id);
  final s = (await c.procurement.createSupplier(const SupplierDetails(name: 'XST')))!;
  await c.procurement.addCandidate(line.id, s.id);
  return (c: c, line: line, s: s, a: a, b: b);
}

void main() {
  test('diňe garalama bar bolsa duşuşyk başlamaýar', () async {
    final e = await env(publish: false);
    expect(await e.c.startLineVisit(e.line.id, e.s.id), isNull);
    expect(e.c.qa.visits, isEmpty);
  });

  test('duşuşyk: wersiýanyň soraglary, soňra goşmaça soraglar; ölçegler kitaphanadan; baglanyşyk', () async {
    final e = await env();
    final x = (await e.c.qa.createTemplate(title: 'Zawody görmek bolarmy?', type: AnswerType.yesNo))!;
    await e.c.procurement.addExtras(e.line.id, e.s.id, [x.id]);
    final v = (await e.c.startLineVisit(e.line.id, e.s.id))!;
    final version = e.c.procurement.currentVersion(e.line.id)!;
    final extra = e.c.procurement.extras(e.line.id, e.s.id).single;
    expect(v.title, 'XST — Ekstruziýa');
    expect(v.status, VisitStatus.inProgress);
    expect((v.proc!.lineId, v.proc!.supplierId, v.proc!.versionNo), (e.line.id, e.s.id, version.no));
    expect(v.questions.map((q) => q.title), ['Öndürijilik', 'Kepillik', 'Zawody görmek bolarmy?']);
    expect(v.questions.map((q) => q.formQuestionId), [...version.questions.map((q) => q.id), extra.id]);
    expect((v.questions.first.reject, v.questions.first.accept), ('200 kg/sag diýilýär', 'Ýazmaça kg/sag'));
    expect(v.questions[1].hasCriteria, isFalse);
    expect(e.c.qa.lineVisits(e.line.id).single.id, v.id);
  });

  test('geçirmek: täze, deň, tapawutly we jogapsyz; tassyklanany ýazylýar, elde ýazylan goralýar', () async {
    final e = await env();
    final c = e.c, pc = c.procurement;
    final version = pc.currentVersion(e.line.id)!;
    final fa = version.questions[0].id, fb = version.questions[1].id;
    final v = (await c.startLineVisit(e.line.id, e.s.id))!;
    final qa = v.questions[0].id, qb = v.questions[1].id;

    await c.qa.setAnswer(v.id, qa, const TextValue('220 kg/sag'));
    await c.qa.setVerdict(v.id, qa, Verdict.accept);
    var imp = c.visitAnswerImport(v.id)!;
    expect(imp.file, isNull);
    expect((imp.lineId, imp.supplierId, imp.versionNo), (e.line.id, e.s.id, version.no));
    expect([for (final i in imp.items) (i.question!.id, i.kind)], [(fa, ReviewKind.matched), (fb, ReviewKind.missing)]);

    // elde ýazylan jogap bar: tapawutly bolsa «overwrite», deň bolsa «same»
    await pc.setAnswerValue(e.line.id, e.s.id, version.no, fb, const TextValue('1 ýyl'));
    await c.qa.setAnswer(v.id, qb, const TextValue('2 ýyl'));
    imp = c.visitAnswerImport(v.id)!;
    expect(imp.items.map((i) => i.kind), [ReviewKind.matched, ReviewKind.overwrite]);

    // diňe A saýlanýar: B-niň elde ýazylan jogaby galýar
    final n = await c.confirmAnswerImport(imp, {fa: imp.items.first.incoming!});
    expect(n, 1);
    final got = pc.answers(e.line.id, e.s.id, version.no);
    expect(got[fa]!.value, const TextValue('220 kg/sag'));
    expect(got[fa]!.verdict, Verdict.accept);
    expect(got[fb]!.value, const TextValue('1 ýyl'));
    expect(c.library.docs, isEmpty); // faýl ýok: kitaphana resminama goşulmaýar

    imp = c.visitAnswerImport(v.id)!;
    expect(imp.items.first.kind, ReviewKind.same);
  });

  test('gulplanan taslamada geçirip bolmaýar; baglanyşyksyz duşuşykda import ýok', () async {
    final e = await env();
    final v = (await e.c.startLineVisit(e.line.id, e.s.id))!;
    expect(e.c.canTransferVisit(v.id), isTrue);
    await e.c.procurement.setProjectStatus(e.line.projectId, ProjectStatus.completed);
    expect(e.c.canTransferVisit(v.id), isFalse);

    await e.c.procurement.setProjectStatus(e.line.projectId, ProjectStatus.evaluation);
    expect(e.c.canTransferVisit(v.id), isTrue);
    await e.c.procurement.removeCandidate(e.line.id, e.s.id); // üpjünçi liniýadan aýryldy
    expect(e.c.canTransferVisit(v.id), isFalse);

    final free = await e.c.qa.startFreeVisit(templateIds: [e.a.id]);
    expect(e.c.visitAnswerImport(free.id), isNull);
    expect(e.c.canTransferVisit(free.id), isFalse);
  });
}
