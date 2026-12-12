import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/comparison.dart';

FormQuestion q(String id, {AnswerType type = AnswerType.number, String unit = ''}) =>
    FormQuestion(id: id, sourceId: 's-$id', title: 'Sorag $id', type: type, unit: unit);

QuestionnaireVersion v(int no, List<FormQuestion> qs) =>
    QuestionnaireVersion(no: no, publishedAt: DateTime(2026, 1, no), questions: qs);

QuestionAnswer n(double x, [String unit = '']) => QuestionAnswer(value: NumberValue(x, unit));

Criterion crit(String id, double w, {ScoreDirection dir = ScoreDirection.higher}) =>
    Criterion(id: id, name: id, weight: w, direction: dir);

void main() {
  group('pul birligi', () {
    test('şol bir birlik üýtgemeýär; kurs bar bolsa geçirilýär; kurs ýok bolsa null', () {
      expect(convertMoney(const Money(100, 'USD'), 'USD', const {}), const Money(100, 'USD'));
      expect(convertMoney(const Money(1000, 'CNY'), 'USD', const {'CNY': 0.14})!.amount, closeTo(140, 1e-9));
      expect(convertMoney(const Money(10, 'EUR'), 'USD', const {'CNY': 0.14}), isNull);
      expect(convertMoney(const Money(10, 'EUR'), '', const {}), isNull);
    });

    test('deňeşdirilýän bahalar: esasy birlik ýok bolsa diňe hemmesi bir birlikde bolsa', () {
      const a = Money(100, 'USD'), b = Money(1000, 'CNY'), c = Money(5, 'EUR');
      expect(comparablePrices({'a': a, 'b': b, 'c': c, 'd': null}, 'USD', {'CNY': 0.14}),
          {'a': const Money(100, 'USD'), 'b': const Money(140, 'USD'), 'c': null, 'd': null});
      expect(
          comparablePrices({'a': a, 'b': const Money(90, 'USD')}, '', const {}), {'a': a, 'b': const Money(90, 'USD')});
      expect(comparablePrices({'a': a, 'b': b}, '', const {}), {'a': null, 'b': null});
    });
  });

  group('deňeşdirmek', () {
    test('dürli wersiýalar: umumy we diňe käbirinde; soralmadyk, jogapsyz, jogaply aýratyn', () {
      final c = buildComparison(
        supplierIds: ['a', 'b'],
        versions: {
          'a': v(1, [q('q1'), q('q2')]),
          'b': v(2, [q('q1'), q('q3')])
        },
        answers: {
          'a': {'q1': n(5), 'q2': const QuestionAnswer()},
          'b': {'q3': n(2)},
        },
      );
      expect(c.mixedVersions, isTrue);
      expect(c.common.map((r) => r.q.id), ['q1']);
      expect(c.partial.map((r) => r.q.id), ['q2', 'q3']);
      final q1 = c.common.single;
      expect((q1.cells['a']!.kind, q1.cells['b']!.kind), (CellKind.answered, CellKind.missing));
      final q2 = c.partial.first;
      expect((q2.cells['a']!.kind, q2.cells['b']!.kind), (CellKind.missing, CellKind.notAsked));
      expect(q1.hasMissing, isTrue);
    });

    test('san: ölçeg birmeňzeş bolsa deňeşdirilýär; dürli bolsa ýok; tapawut bellenýär', () {
      final c = buildComparison(
        supplierIds: ['a', 'b', 'c'],
        versions: {
          for (final s in ['a', 'b', 'c']) s: v(1, [q('k', unit: 't'), q('u'), q('same', type: AnswerType.yesNo)])
        },
        answers: {
          'a': {'k': n(500, 't'), 'u': n(1, 'kg'), 'same': const QuestionAnswer(value: YesNoValue(YesNo.yes))},
          'b': {'k': n(700, 't'), 'u': n(1, 't'), 'same': const QuestionAnswer(value: YesNoValue(YesNo.yes))},
          'c': {'same': const QuestionAnswer(value: YesNoValue(YesNo.yes))},
        },
      );
      expect(c.mixedVersions, isFalse);
      final k = c.common[0], u = c.common[1], same = c.common[2];
      expect((k.numeric, u.numeric, same.numeric), (true, false, false));
      expect(k.numbers, {'a': 500.0, 'b': 700.0, 'c': null});
      expect((k.differs, same.differs, same.hasMissing), (true, false, false));
    });

    test('degişli däl jogap jogapsyz sanalmaýar, san hökmünde alynmaýar', () {
      final c = buildComparison(
        supplierIds: ['a'],
        versions: {
          'a': v(1, [q('k')])
        },
        answers: {
          'a': {'k': const QuestionAnswer(value: NumberValue(3), notApplicable: true)},
        },
      );
      final r = c.common.single;
      expect((r.cells['a']!.kind, r.numbers['a'], r.hasMissing), (CellKind.answered, null, false));
    });
  });

  group('baha bermek', () {
    final scores = {
      'price': {'a': const Score(5), 'b': const Score(4)},
      'cap': {'a': const Score(3)},
    };

    test('agramlar 100%: doly bahalanan firmanyň jemi; doly däl firmanyňky ýok (0 däl)', () {
      final e = LineEvaluation(lineId: 'l', scale: 5, criteria: [crit('price', 60), crit('cap', 40)], scores: scores);
      final r = evaluate(e, ['a', 'b']);
      expect((r.weightSum, r.weightsOk, r.complete), (100.0, true, false));
      expect(r.totals['a'], closeTo(84, 1e-9));
      expect(r.totals['b'], isNull);
      expect(r.missing, {'a': 0, 'b': 1});
      expect(r.ranking, ['a']);
    });

    test('agramlaryň jemi 100 däl: hiç kime jemi ýok', () {
      final e = LineEvaluation(lineId: 'l', scale: 5, criteria: [crit('price', 60), crit('cap', 30)], scores: scores);
      final r = evaluate(e, ['a']);
      expect((r.weightSum, r.weightsOk, r.complete, r.totals['a']), (90.0, false, false, null));
      expect(r.ranking, isEmpty);
    });

    test('ölçütsiz baha doly däl', () {
      final r = evaluate(const LineEvaluation(lineId: 'l'), ['a']);
      expect((r.weightsOk, r.complete), (false, false));
    });

    test('teklip edilýän bal: arzan gowy, gymmat erbet; deň bolsa iň ýokary; bahasyzlar ýok', () {
      expect(
          suggestScores({'a': 100, 'b': 150, 'c': 200, 'd': null}, ScoreDirection.lower, 5), {'a': 5, 'b': 3, 'c': 1});
      expect(suggestScores({'a': 100, 'b': 200}, ScoreDirection.higher, 10), {'a': 1, 'b': 10});
      expect(suggestScores({'a': 7, 'b': 7}, ScoreDirection.higher, 5), {'a': 5, 'b': 5});
    });
  });
}
