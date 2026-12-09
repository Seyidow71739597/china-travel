import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../models/leg.dart';
import '../models/plan.dart';
import '../models/plan_codes.dart';

/// Servislerin ürettiği kodları ve sayıları seçili dile çevirir.

String categoryLabel(AppLocalizations l, PlaceCategory c) => switch (c) {
      PlaceCategory.factory => l.catFactory,
      PlaceCategory.bazaar => l.catBazaar,
      PlaceCategory.market => l.catMarket,
      PlaceCategory.restaurant => l.catRestaurant,
      PlaceCategory.office => l.catOffice,
      PlaceCategory.other => l.catOther,
    };

IconData categoryIcon(PlaceCategory c) => switch (c) {
      PlaceCategory.factory => LucideIcons.factory,
      PlaceCategory.bazaar => LucideIcons.store,
      PlaceCategory.market => LucideIcons.shoppingBasket,
      PlaceCategory.restaurant => LucideIcons.utensils,
      PlaceCategory.office => LucideIcons.building2,
      PlaceCategory.other => LucideIcons.mapPin,
    };

/// Kategori rengi: ikon bu renkte, kutucuk zemini bunun açığı.
Color categoryColor(PlaceCategory c) => switch (c) {
      PlaceCategory.factory => const Color(0xFF7C3AED), // mor
      PlaceCategory.bazaar => const Color(0xFFEA580C), // turuncu
      PlaceCategory.market => const Color(0xFF16A34A), // yeşil
      PlaceCategory.restaurant => const Color(0xFFDC2626), // kırmızı
      PlaceCategory.office => const Color(0xFF2563EB), // mavi
      PlaceCategory.other => const Color(0xFF6B7280), // gri
    };

/// Durağın neden bu sırada olduğu: «Size iň ýakyn», «‹önceki› ýerinden iň ýakyn».
String reasonText(AppLocalizations l, StopReason r, String? prevName) => switch (r) {
      StopReason.nearestToYou => l.reasonNearestToYou,
      StopReason.firstInList => l.reasonFirstInList,
      StopReason.nearestNext => l.reasonNearestNext(prevName ?? ''),
      StopReason.next => l.reasonNext(prevName ?? ''),
    };

/// İki durak arası yol: «4,1 km · 12 min»; tahminse ≈. Yol yoksa null.
String? legText(AppLocalizations l, Leg leg) {
  if (leg.durationSec == 0 && leg.distanceM == 0) return null;
  final approx = leg.estimated ? '≈' : '';
  return '$approx${formatDistance(l, leg.distanceM)} · $approx${formatDuration(l, leg.durationSec)}';
}

String warningLabel(AppLocalizations l, PlanWarning w) => switch (w) {
      PlanWarning.noApiKey => l.warnNoApiKey,
      PlanWarning.quotaExceeded => l.warnQuota,
      PlanWarning.connectionError => l.warnConnection,
      PlanWarning.apiError => l.warnApiError,
      PlanWarning.noLocation => l.warnNoLocation,
      PlanWarning.farFromStart => l.warnFarFromStart,
    };

String errorLabel(AppLocalizations l, AppError e) => switch (e) {
      AppError.invalidKey => l.errInvalidKey,
      AppError.quotaExceeded => l.errQuota,
      AppError.network => l.errNetwork,
      AppError.noPlaces => l.errNoPlaces,
      AppError.allVisited => l.errAllVisited,
      AppError.other => l.errOther,
    };

String formatDuration(AppLocalizations l, int sec) {
  final total = (sec / 60).round();
  final h = total ~/ 60, m = total % 60;
  if (h == 0) return l.durMinutes(m);
  return m == 0 ? l.hoursN(h) : l.durHoursMinutes(h, m);
}

/// Gün içi dakika → "09:05".
String formatClock(int minuteOfDay) {
  final h = (minuteOfDay ~/ 60) % 24, m = minuteOfDay % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

String formatDistance(AppLocalizations l, int meters) {
  if (meters < 1000) return l.meters(meters);
  return l.kilometers((meters / 1000).toStringAsFixed(1).replaceAll('.', ','));
}
