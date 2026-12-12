import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/question_import.dart';

import 'qa_controller_test.dart' show qa;

const _row = QuestionImportItem(
    section: 'Liniýa', text: 'Öndürijilik', reject: '«200 kg/sag» diýilýär', accept: 'Kepillendirilen kg/sag ýazmaça');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ölçütler şablonda, görüşme kopyasında ve JSON-da saklanır', () async {
    final c = await qa();
    await c.importQuestions(groupName: 'Ekstruziýa', type: AnswerType.longText, items: const [_row]);
    final t = c.libraryQuestions.single;
    expect((t.reject, t.accept, t.hasCriteria), (_row.reject, _row.accept, true));
    expect(QuestionTemplate.fromJson(t.toJson()).accept, _row.accept);
    await c.assign('p1', [t.id]);
    final v = await c.startVisit('p1', 'Zawod');
    final q = v.questions.single;
    expect((q.reject, q.accept), (_row.reject, _row.accept));
    expect(VisitQuestion.fromJson(q.toJson()).reject, _row.reject);
  });

  test('✓/✗ işareti: verilir, kaldırılır, cevaplanmış sayılır, kilitte değişmez', () async {
    final c = await qa();
    await c.importQuestions(groupName: 'G', type: AnswerType.longText, items: const [_row]);
    await c.assign('p1', [c.libraryQuestions.single.id]);
    final v = await c.startVisit('p1', 'Zawod');
    final qid = v.questions.single.id;
    expect(c.answerOf(v.id, qid)!.status, AnswerStatus.unanswered);
    await c.setVerdict(v.id, qid, Verdict.reject);
    expect(c.answerOf(v.id, qid)!.verdict, Verdict.reject);
    expect(c.answerOf(v.id, qid)!.status, AnswerStatus.answered);
    expect(QuestionAnswer.fromJson(c.answerOf(v.id, qid)!.toJson()).verdict, Verdict.reject);
    await c.setVerdict(v.id, qid, Verdict.none);
    expect(c.answerOf(v.id, qid)!.verdict, Verdict.none);
    await c.setVerdict(v.id, qid, Verdict.accept);
    await c.setVisitStatus(v.id, VisitStatus.completed);
    await c.setVerdict(v.id, qid, Verdict.reject);
    expect(c.answerOf(v.id, qid)!.verdict, Verdict.accept);
  });

  test('aynı ad farklı ölçütle yeni sorudur; aynı ad ve ölçüt «var» sayılır', () async {
    final c = await qa();
    await c.importQuestions(groupName: 'G', type: AnswerType.longText, items: const [_row]);
    expect(c.hasQuestion('Öndürijilik', reject: _row.reject, accept: _row.accept), isTrue);
    expect(c.hasQuestion('Öndürijilik', reject: 'başga', accept: _row.accept), isFalse);
    expect(c.hasQuestion('öndürijilik '), isFalse); // ölçütsüz soru yok
  });

  test('yerden bağımsız görüşme: seçilen sorularla, adıyla, yer boş', () async {
    final c = await qa();
    await c.importQuestions(groupName: 'G', type: AnswerType.shortText, items: const [
      QuestionImportItem(section: '', text: 'A?'),
      QuestionImportItem(section: '', text: 'B?'),
      QuestionImportItem(section: '', text: 'C?'),
    ]);
    final ids = [for (final q in c.libraryQuestions) q.id];
    final v = await c.startFreeVisit(title: ' XST ', templateIds: [ids[2], ids[0]]);
    expect((v.locationId, v.title, v.status), ('', 'XST', VisitStatus.inProgress));
    expect(v.questions.map((q) => q.title).join(','), 'A?,C?'); // kütüphane sırası
    expect(c.visits.single.id, v.id);
    expect(c.questionsFor(''), isEmpty); // yere soru bağlanmadı
  });
}
