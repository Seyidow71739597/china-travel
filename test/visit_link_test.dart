import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/storage.dart';
import 'package:travel_planner/state/qa_controller.dart';

import 'qa_controller_test.dart' show FakePhotos, qa;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final now = DateTime(2026, 12, 15);
  Visit visit({VisitLink? link, String? fq}) => Visit(
        id: 'v1',
        locationId: '',
        locationName: '',
        title: 'XST — Ekstruziýa',
        plannedAt: now,
        createdAt: now,
        updatedAt: now,
        proc: link,
        questions: [VisitQuestion(id: 'q1', title: 'Öndürijilik', type: AnswerType.longText, formQuestionId: fq)],
      );

  test('baglanyşyk JSON-da saklanýar we okalýar', () {
    final v =
        Visit.fromJson(visit(link: const VisitLink(lineId: 'L', supplierId: 'S', versionNo: 2), fq: 'F1').toJson());
    expect((v.proc!.lineId, v.proc!.supplierId, v.proc!.versionNo), ('L', 'S', 2));
    expect(v.questions.single.formQuestionId, 'F1');
  });

  test('baglanyşyksyz duşuşyk köne JSON ýaly: «proc» we «fq» ýazylmaýar', () {
    final j = visit().toJson();
    expect(j.containsKey('proc'), isFalse);
    expect((j['questions'] as List).single.containsKey('fq'), isFalse);
    final v = Visit.fromJson(j);
    expect(v.proc, isNull);
    expect(v.questions.single.formQuestionId, isNull);
  });

  test('startLinkedVisit: başlanýar, tertip we baglanyşyk saklanýar; liniýa boýunça sanaw', () async {
    final c = await qa();
    const link = VisitLink(lineId: 'L', supplierId: 'S', versionNo: 1);
    final v = await c.startLinkedVisit(title: 'XST — Ekstruziýa', link: link, questions: const [
      VisitQuestion(id: 'x', title: 'A', type: AnswerType.shortText, formQuestionId: 'F1', reject: 'r'),
      VisitQuestion(id: 'y', title: 'B', type: AnswerType.yesNo, formQuestionId: 'F2'),
    ]);
    expect(v.status, VisitStatus.inProgress);
    expect(v.locationId, '');
    expect([for (final q in v.questions) (q.title, q.order, q.formQuestionId)], [('A', 0, 'F1'), ('B', 1, 'F2')]);
    expect(v.questions.first.reject, 'r');
    expect(v.questions.map((q) => q.id).toSet().length, 2);
    expect(c.lineVisits('L').single.id, v.id);
    expect(c.lineVisits('other'), isEmpty);

    // ýatda saklanýar
    final again = QaController(storage: Storage(), photos: FakePhotos());
    await again.load();
    expect(again.visitById(v.id)!.proc!.supplierId, 'S');
  });
}
