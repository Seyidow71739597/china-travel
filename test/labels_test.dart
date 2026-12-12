import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:travel_planner/l10n/app_localizations.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/plan.dart';
import 'package:travel_planner/models/plan_codes.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/ui/labels.dart';

void main() {
  late AppLocalizations tk, ru;
  setUpAll(() async {
    tk = await AppLocalizations.delegate.load(const Locale('tk'));
    ru = await AppLocalizations.delegate.load(const Locale('ru'));
  });

  test('reasonText ve legText tk/ru', () {
    expect(reasonText(tk, StopReason.nearestToYou, null), 'Size iň ýakyn');
    expect(reasonText(ru, StopReason.nearestToYou, null), 'Ближе всего к вам');
    expect(reasonText(tk, StopReason.nearestNext, 'Bazar'), '«Bazar» ýerinden iň ýakyn');
    expect(reasonText(ru, StopReason.next, 'Рынок'), 'Дальше от «Рынок»');
    expect(reasonText(tk, StopReason.firstInList, null), 'Sanawda birinji');
    expect(legText(tk, const Leg(durationSec: 720, distanceM: 4100)), '4,1 km · 12 min');
    expect(legText(ru, const Leg(durationSec: 720, distanceM: 4100, estimated: true)), '≈4,1 км · ≈12 мин');
    const fly = Leg(durationSec: 7 * 3600, distanceM: 2950000, estimated: true, flight: true);
    expect(legText(tk, fly), startsWith('Uçar · ≈2950 km · ≈7'));
    expect(warningLabel(ru, PlanWarning.beyondEndDate), 'Маршрут не помещается в даты поездки');
    expect(legText(tk, const Leg(durationSec: 0, distanceM: 0)), isNull);
  });

  test('formatDistance / formatDuration / formatClock', () {
    expect(formatDistance(tk, 4100), '4,1 km');
    expect(formatDistance(ru, 4100), '4,1 км');
    expect(formatDistance(tk, 850), '850 m');
    expect(formatDuration(tk, 4 * 3600 + 28 * 60), '4 sag 28 min');
    expect(formatDuration(tk, 3600), '1 sag');
    expect(formatDuration(ru, 7200), '2 ч');
    expect(formatClock(9 * 60 + 5), '09:05');
  });

  test('her kategori ve uyarının etiketi var', () {
    for (final c in PlaceCategory.values) {
      expect(categoryLabel(tk, c), isNotEmpty);
      expect(categoryIcon(c).fontPackage, 'lucide_icons_flutter'); // Lucide
    }
    // her kategorinin kendi rengi (pastel kutucuk + renkli ikon)
    final colors = {for (final c in PlaceCategory.values) categoryColor(c)};
    expect(colors.length, PlaceCategory.values.length);
    expect(categoryLabel(tk, PlaceCategory.factory), 'Fabrik');
    expect(categoryLabel(ru, PlaceCategory.bazaar), 'Рынок');
    expect(categoryLabel(tk, PlaceCategory.hotel), 'Myhmanhana');
    expect(categoryLabel(ru, PlaceCategory.hotel), 'Гостиница');
    expect(categoryLabel(tk, PlaceCategory.location), 'Ýer');
    expect(categoryLabel(ru, PlaceCategory.location), 'Место');
    expect(categoryIcon(PlaceCategory.location), LucideIcons.mapPin);
    expect(categoryIcon(PlaceCategory.other), LucideIcons.ellipsis);
    for (final w in PlanWarning.values) {
      expect(warningLabel(tk, w), isNotEmpty);
    }
    expect(warningLabel(tk, PlanWarning.noLocation), tk.warnNoLocation);
    for (final e in AppError.values) {
      expect(errorLabel(ru, e), isNotEmpty);
    }
  });

  test('soru türü ve önceliğin etiketi tk/ru', () {
    expect(answerTypeLabel(tk, AnswerType.yesNo), 'Hawa / Ýok');
    expect(answerTypeLabel(ru, AnswerType.multiChoice), 'Несколько вариантов');
    expect(priorityLabel(tk, QuestionPriority.high), 'Ýokary');
    for (final l in [tk, ru]) {
      for (final t in AnswerType.values) {
        expect(answerTypeLabel(l, t), isNotEmpty);
      }
      for (final s in VisitStatus.values) {
        expect(visitStatusLabel(l, s), isNotEmpty);
      }
      for (final p in QuestionPriority.values) {
        expect(priorityLabel(l, p), isNotEmpty);
      }
    }
  });

  test('cevap metni: her tür, degişli däl, cevapsız', () {
    VisitQuestion q(AnswerType t, QuestionAnswer a) => VisitQuestion(
        id: 'q',
        title: 'T',
        type: t,
        options: const [ChoiceOption('o1', 'Nagt'), ChoiceOption('o2', 'Kart')],
        answer: a);
    expect(answerText(tk, q(AnswerType.yesNo, const QuestionAnswer(value: YesNoValue(YesNo.yes)))), 'Hawa');
    expect(answerText(ru, q(AnswerType.yesNo, const QuestionAnswer(value: YesNoValue(YesNo.no)))), 'Нет');
    expect(answerText(tk, q(AnswerType.shortText, const QuestionAnswer(value: TextValue('ABC')))), 'ABC');
    expect(answerText(tk, q(AnswerType.number, const QuestionAnswer(value: NumberValue(1200, 'PCS')))), '1200 PCS');
    expect(answerText(tk, q(AnswerType.number, const QuestionAnswer(value: NumberValue(2.5)))), '2.5');
    expect(answerText(tk, q(AnswerType.singleChoice, const QuestionAnswer(value: ChoiceValue('o2')))), 'Kart');
    expect(answerText(tk, q(AnswerType.multiChoice, const QuestionAnswer(value: MultiChoiceValue(['o1', 'o2'])))),
        'Nagt, Kart');
    expect(answerText(tk, q(AnswerType.date, QuestionAnswer(value: DateValue(DateTime(2027, 1, 5))))), '05.01.2027');
    expect(answerText(tk, q(AnswerType.shortText, const QuestionAnswer(notApplicable: true))), 'Degişli däl');
    expect(answerText(tk, q(AnswerType.shortText, const QuestionAnswer())), '—');
  });
}
