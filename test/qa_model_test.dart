import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/qa.dart';

final t0 = DateTime(2026, 12, 11, 10);

QuestionTemplate tpl({String id = 'q1', AnswerType type = AnswerType.yesNo, List<ChoiceOption> options = const []}) =>
    QuestionTemplate(
      id: id,
      title: 'Zawod öz önümini öndürýärmi?',
      description: 'açıklama',
      type: type,
      options: options,
      groupId: 'g1',
      tags: const ['önüm'],
      priority: QuestionPriority.high,
      required: true,
      createdAt: t0,
      updatedAt: t0,
    );

void main() {
  test('QuestionTemplate JSON gidip gelir; metin olduğu gibi kalır', () {
    final q = tpl(type: AnswerType.singleChoice, options: const [ChoiceOption('o1', 'Bar'), ChoiceOption('o2', 'Ýok')]);
    final back = QuestionTemplate.fromJson(q.toJson());
    expect(back.title, 'Zawod öz önümini öndürýärmi?');
    expect(back.type, AnswerType.singleChoice);
    expect(back.options.map((o) => (o.id, o.label)), [('o1', 'Bar'), ('o2', 'Ýok')]);
    expect(back.groupId, 'g1');
    expect(back.tags, ['önüm']);
    expect(back.priority, QuestionPriority.high);
    expect(back.required, isTrue);
    expect(back.inLibrary, isTrue);
    expect(back.active, isTrue);
  });

  test('AnswerValue: her tür JSON gidip gelir', () {
    final values = <AnswerValue>[
      const YesNoValue(YesNo.no),
      const TextValue('ABC Ltd'),
      const NumberValue(1200, 'PCS'),
      const ChoiceValue('o2'),
      const MultiChoiceValue(['o1', 'o3']),
      DateValue(DateTime(2027, 1, 15)),
    ];
    for (final v in values) {
      expect(AnswerValue.fromJson(v.toJson()), v, reason: v.runtimeType.toString());
    }
  });

  test('cevapsız «ýok» değildir; degişli däl ayrı durum', () {
    const empty = QuestionAnswer();
    expect(empty.status, AnswerStatus.unanswered);
    expect(const QuestionAnswer(value: YesNoValue(YesNo.no)).status, AnswerStatus.answered);
    expect(const QuestionAnswer(value: YesNoValue(YesNo.notApplicable)).status, AnswerStatus.notApplicable);
    expect(const QuestionAnswer(notApplicable: true).status, AnswerStatus.notApplicable);
    expect(const QuestionAnswer(value: TextValue('  ')).status, AnswerStatus.unanswered); // boş metin cevap değil
    expect(const QuestionAnswer(value: MultiChoiceValue([])).status, AnswerStatus.unanswered);
  });

  test('VisitQuestion anlık görüntüsü: şablonun o anki hali ve kaynak id', () {
    final vq = VisitQuestion.snapshot(tpl(), id: 'vq1', order: 3);
    expect(vq.sourceId, 'q1');
    expect(vq.title, 'Zawod öz önümini öndürýärmi?');
    expect(vq.type, AnswerType.yesNo);
    expect(vq.required, isTrue);
    expect(vq.order, 3);
    expect(vq.answer.status, AnswerStatus.unanswered);
  });

  test('Visit JSON gidip gelir: sorular, cevaplar, ekler, follow-up', () {
    final v = Visit(
      id: 'v1',
      locationId: 'p1',
      locationName: 'ABC Electronics',
      title: 'Ilkinji duşuşyk',
      plannedAt: t0,
      status: VisitStatus.inProgress,
      notes: 'umumy bellik',
      createdAt: t0,
      updatedAt: t0,
      questions: [
        VisitQuestion.snapshot(tpl(), id: 'vq1', order: 0).copyWith(
          answer: QuestionAnswer(
            value: const YesNoValue(YesNo.yes),
            note: 'Nusga berip bilerler.\n5 iş güni.',
            followUp: true,
            followUpDate: DateTime(2026, 12, 14),
            followUpNote: 'Katalog sora',
            attachments: [
              AnswerAttachment(
                  id: 'a1', kind: AttachmentKind.photo, photoPath: '/p/1.jpg', caption: 'zal', createdAt: t0),
              AnswerAttachment(id: 'a2', kind: AttachmentKind.document, documentId: 'doc9', createdAt: t0),
            ],
            updatedAt: t0,
          ),
        ),
      ],
    );
    final back = Visit.fromJson(v.toJson());
    expect(back.locationName, 'ABC Electronics');
    expect(back.status, VisitStatus.inProgress);
    final a = back.questions.single.answer;
    expect(a.value, const YesNoValue(YesNo.yes));
    expect(a.note, 'Nusga berip bilerler.\n5 iş güni.');
    expect(a.followUp, isTrue);
    expect(a.followUpDate, DateTime(2026, 12, 14));
    expect(a.attachments.map((x) => x.kind), [AttachmentKind.photo, AttachmentKind.document]);
    expect(a.attachments.last.documentId, 'doc9');
  });

  test('ilerleme: tamamlanan = cevaplı + degişli däl; zorunlu kalan; ek sayıları', () {
    VisitQuestion q(String id, QuestionAnswer a, {bool required = false}) =>
        VisitQuestion.snapshot(tpl(id: id), id: id, order: 0).copyWith(answer: a, required: required);
    final v = Visit(
      id: 'v',
      locationId: 'p',
      locationName: 'P',
      title: 'T',
      plannedAt: t0,
      createdAt: t0,
      updatedAt: t0,
      questions: [
        q('1', const QuestionAnswer(value: YesNoValue(YesNo.no))),
        q('2', const QuestionAnswer(notApplicable: true)),
        q('3', const QuestionAnswer(), required: true),
        q(
            '4',
            QuestionAnswer(followUp: true, attachments: [
              AnswerAttachment(id: 'a', kind: AttachmentKind.photo, photoPath: 'x', createdAt: t0),
              AnswerAttachment(id: 'b', kind: AttachmentKind.document, documentId: 'd', createdAt: t0),
            ])),
      ],
    );
    final p = v.progress;
    expect((p.total, p.answered, p.notApplicable, p.unanswered), (4, 1, 1, 2));
    expect(p.completed, 2);
    expect(p.percent, 50);
    expect(p.requiredLeft, 1);
    expect(p.followUps, 1);
    expect((p.photos, p.documents), (1, 1));
  });

  test('bozuk / eksik alanlar çökmez: bilinmeyen tür ve durum varsayılana düşer', () {
    final q = QuestionTemplate.fromJson({'id': 'x', 'title': 'T', 'type': 'nope', 'createdAt': 'bad'});
    expect(q.type, AnswerType.shortText);
    final v = Visit.fromJson({
      'id': 'v',
      'locationId': 'p',
      'status': '??',
      'questions': [
        {'id': 'q'}
      ]
    });
    expect(v.status, VisitStatus.planned);
    expect(v.questions.single.answer.status, AnswerStatus.unanswered);
    expect(AnswerValue.fromJson({'t': 'unknown'}), isNull);
  });
}
