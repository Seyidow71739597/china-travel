import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/l10n/app_localizations.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/plan.dart';
import 'package:travel_planner/models/plan_codes.dart';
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
    for (final w in PlanWarning.values) {
      expect(warningLabel(tk, w), isNotEmpty);
    }
    expect(warningLabel(tk, PlanWarning.noLocation), tk.warnNoLocation);
    for (final e in AppError.values) {
      expect(errorLabel(ru, e), isNotEmpty);
    }
  });
}
