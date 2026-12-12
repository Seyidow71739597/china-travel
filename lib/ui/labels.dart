import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../models/leg.dart';
import '../models/library.dart';
import '../models/plan.dart';
import '../models/plan_codes.dart';
import '../models/procurement.dart';
import '../models/qa.dart';
import '../models/trip.dart';
import '../services/answer_import.dart';
import '../services/docx/questionnaire_docx.dart';
import '../services/library_search.dart';
import '../services/office/procurement_reports.dart';
import '../services/transfer/transfer_core.dart';
import 'files/file_format.dart';

/// Servislerin ürettiği kodları ve sayıları seçili dile çevirir.

String categoryLabel(AppLocalizations l, PlaceCategory c) => switch (c) {
      PlaceCategory.location => l.catLocation,
      PlaceCategory.factory => l.catFactory,
      PlaceCategory.bazaar => l.catBazaar,
      PlaceCategory.market => l.catMarket,
      PlaceCategory.restaurant => l.catRestaurant,
      PlaceCategory.office => l.catOffice,
      PlaceCategory.hotel => l.catHotel,
      PlaceCategory.other => l.catOther,
    };

IconData categoryIcon(PlaceCategory c) => switch (c) {
      PlaceCategory.location => LucideIcons.mapPin,
      PlaceCategory.factory => LucideIcons.factory,
      PlaceCategory.bazaar => LucideIcons.store,
      PlaceCategory.market => LucideIcons.shoppingBasket,
      PlaceCategory.restaurant => LucideIcons.utensils,
      PlaceCategory.office => LucideIcons.building2,
      PlaceCategory.hotel => LucideIcons.bedDouble,
      PlaceCategory.other => LucideIcons.ellipsis,
    };

/// Kategori rengi: ikon bu renkte, kutucuk zemini bunun açığı.
Color categoryColor(PlaceCategory c) => switch (c) {
      PlaceCategory.location => const Color(0xFF0284C7), // gök mavi
      PlaceCategory.factory => const Color(0xFF7C3AED), // mor
      PlaceCategory.bazaar => const Color(0xFFEA580C), // turuncu
      PlaceCategory.market => const Color(0xFF16A34A), // yeşil
      PlaceCategory.restaurant => const Color(0xFFDC2626), // kırmızı
      PlaceCategory.office => const Color(0xFF2563EB), // mavi
      PlaceCategory.hotel => const Color(0xFF0D9488), // turkuaz
      PlaceCategory.other => const Color(0xFF6B7280), // gri
    };

/// Durağın neden bu sırada olduğu: «Size iň ýakyn», «‹önceki› ýerinden iň ýakyn».
String reasonText(AppLocalizations l, StopReason r, String? prevName) => switch (r) {
      StopReason.nearestToYou => l.reasonNearestToYou,
      StopReason.firstInList => l.reasonFirstInList,
      StopReason.nearestNext => l.reasonNearestNext(prevName ?? ''),
      StopReason.next => l.reasonNext(prevName ?? ''),
      StopReason.firstDestination => l.reasonFirstDestination,
    };

/// İki durak arası yol: «4,1 km · 12 min»; tahminse ≈. Yol yoksa null.
String? legText(AppLocalizations l, Leg leg) {
  if (leg.durationSec == 0 && leg.distanceM == 0) return null;
  final approx = leg.estimated ? '≈' : '';
  final text = '$approx${formatDistance(l, leg.distanceM)} · $approx${formatDuration(l, leg.durationSec)}';
  return leg.flight ? '${l.legFlight} · $text' : text;
}

String warningLabel(AppLocalizations l, PlanWarning w) => switch (w) {
      PlanWarning.noApiKey => l.warnNoApiKey,
      PlanWarning.quotaExceeded => l.warnQuota,
      PlanWarning.connectionError => l.warnConnection,
      PlanWarning.apiError => l.warnApiError,
      PlanWarning.noLocation => l.warnNoLocation,
      PlanWarning.farFromStart => l.warnFarFromStart,
      PlanWarning.startAirport => l.warnStartAirport,
      PlanWarning.beyondEndDate => l.warnBeyondEndDate,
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
  // 100 km'den uzunda ondalık anlamsız (uçuş: «2950 km»)
  if (meters >= 100000) return l.kilometers((meters / 1000).round().toString());
  return l.kilometers((meters / 1000).toStringAsFixed(1).replaceAll('.', ','));
}

/// Belge kategorisinin adı: hazır olanlar çeviriden, özel olanlar kullanıcının yazdığı.
String docCategoryLabel(AppLocalizations l, DocCategory c) {
  if (c.isCustom) return l.localeName == 'ru' ? c.nameRu : c.nameTk;
  return switch (c.id) {
    'company' => l.catCompany,
    'catalog' => l.catCatalog,
    'prices' => l.catPrices,
    'contracts' => l.catContracts,
    'technical' => l.catTechnical,
    'financial' => l.catFinancial,
    'travel' => l.catTravel,
    _ => l.catOther,
  };
}

String docSortLabel(AppLocalizations l, DocSort s) => switch (s) {
      DocSort.name => l.sortName,
      DocSort.added => l.sortAdded,
      DocSort.opened => l.sortOpened,
      DocSort.size => l.sortSize,
      DocSort.category => l.sortCategory,
    };

String answerTypeLabel(AppLocalizations l, AnswerType t) => switch (t) {
      AnswerType.yesNo => l.typeYesNo,
      AnswerType.shortText => l.typeShortText,
      AnswerType.longText => l.typeLongText,
      AnswerType.number => l.typeNumber,
      AnswerType.singleChoice => l.typeSingleChoice,
      AnswerType.multiChoice => l.typeMultiChoice,
      AnswerType.date => l.typeDate,
    };

IconData answerTypeIcon(AnswerType t) => switch (t) {
      AnswerType.yesNo => LucideIcons.circleCheck,
      AnswerType.shortText => LucideIcons.textCursor,
      AnswerType.longText => LucideIcons.alignLeft,
      AnswerType.number => LucideIcons.hash,
      AnswerType.singleChoice => LucideIcons.circleDot,
      AnswerType.multiChoice => LucideIcons.listChecks,
      AnswerType.date => LucideIcons.calendar,
    };

String priorityLabel(AppLocalizations l, QuestionPriority p) => switch (p) {
      QuestionPriority.none => l.prioNone,
      QuestionPriority.low => l.prioLow,
      QuestionPriority.medium => l.prioMedium,
      QuestionPriority.high => l.prioHigh,
    };

Color priorityColor(QuestionPriority p) => switch (p) {
      QuestionPriority.none => const Color(0xFF9CA3AF),
      QuestionPriority.low => const Color(0xFF10B981),
      QuestionPriority.medium => const Color(0xFFF59E0B),
      QuestionPriority.high => const Color(0xFFDC2626),
    };

String visitStatusLabel(AppLocalizations l, VisitStatus s) => switch (s) {
      VisitStatus.planned => l.statusPlanned,
      VisitStatus.inProgress => l.statusInProgress,
      VisitStatus.completed => l.statusCompleted,
      VisitStatus.cancelled => l.statusCancelled,
    };

Color visitStatusColor(VisitStatus s) => switch (s) {
      VisitStatus.planned => const Color(0xFF6B7280),
      VisitStatus.inProgress => const Color(0xFF2563EB),
      VisitStatus.completed => const Color(0xFF10B981),
      VisitStatus.cancelled => const Color(0xFFDC2626),
    };

String projectStatusLabel(AppLocalizations l, ProjectStatus s) => switch (s) {
      ProjectStatus.draft => l.procStatusDraft,
      ProjectStatus.preparation => l.procStatusPreparation,
      ProjectStatus.evaluation => l.procStatusEvaluation,
      ProjectStatus.comparison => l.procStatusComparison,
      ProjectStatus.decisionPending => l.procStatusDecisionPending,
      ProjectStatus.completed => l.procStatusCompleted,
      ProjectStatus.archived => l.procStatusArchived,
    };

Color projectStatusColor(ProjectStatus s) => switch (s) {
      ProjectStatus.draft => const Color(0xFF6B7280),
      ProjectStatus.preparation => const Color(0xFF0EA5E9),
      ProjectStatus.evaluation => const Color(0xFF2563EB),
      ProjectStatus.comparison => const Color(0xFF7C3AED),
      ProjectStatus.decisionPending => const Color(0xFFF59E0B),
      ProjectStatus.completed => const Color(0xFF10B981),
      ProjectStatus.archived => const Color(0xFF9CA3AF),
    };

/// Ziyaretteki cevabın okunur hâli (karşılaştırma, arama sonuçları); cevapsız «—».
String answerText(AppLocalizations l, VisitQuestion q) => _answerText(l, q.options, q.answer);

/// Satın alma cevabının okunur hâli; cevap yoksa «—».
String formAnswerText(AppLocalizations l, FormQuestion q, QuestionAnswer? a) =>
    a == null ? '—' : _answerText(l, q.options, a);

String _answerText(AppLocalizations l, List<ChoiceOption> options, QuestionAnswer a) {
  if (a.notApplicable) return l.answerNa;
  String opts(Iterable<String> ids) => [
        for (final o in options)
          if (ids.contains(o.id)) o.label,
      ].join(', ');
  final t = switch (a.value) {
    null => '',
    YesNoValue(:final value) => switch (value) {
        YesNo.yes => l.answerYes,
        YesNo.no => l.answerNo,
        YesNo.notApplicable => l.answerNa,
      },
    TextValue(:final text) => text.trim(),
    NumberValue(:final value, :final unit) =>
      '${value == value.roundToDouble() ? value.toInt() : value}${unit.isEmpty ? '' : ' $unit'}',
    ChoiceValue(:final optionId) => opts([optionId]),
    MultiChoiceValue(:final optionIds) => opts(optionIds),
    DateValue(:final date) => formatDate(date),
  };
  return t.isEmpty ? '—' : t;
}

String quoteItemLabel(AppLocalizations l, QuoteItemKind k) => switch (k) {
      QuoteItemKind.equipment => l.qtItemEquipment,
      QuoteItemKind.transport => l.qtItemTransport,
      QuoteItemKind.installation => l.qtItemInstallation,
      QuoteItemKind.commissioning => l.qtItemCommissioning,
      QuoteItemKind.training => l.qtItemTraining,
      QuoteItemKind.tax => l.qtItemTax,
      QuoteItemKind.other => l.qtItemOther,
    };

/// Tutar ve para birimi: «1 200 000 USD».
String formatMoney(Money m) => '${formatAmount(m.amount)} ${m.currency}'.trim();

/// Tutar: binlik boşlukla, kesir varsa iki hane (1 200 000 / 1 500,50).
String formatAmount(double v) {
  final neg = v < 0;
  final cents = (v.abs() * 100).round();
  final digits = (cents ~/ 100).toString();
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(' ');
    b.write(digits[i]);
  }
  final frac = cents % 100;
  return '${neg ? '-' : ''}$b${frac == 0 ? '' : ',${frac.toString().padLeft(2, '0')}'}';
}

/// Elle yazılan tutar: boşluklar atılır; hem «,» hem «.» varsa «,» binliktir, yalnız «,» varsa ondalıktır.
/// Boş metin → null; çözülemezse [double.nan].
double? parseAmount(String s) {
  var t = s.replaceAll(RegExp(r'\s'), '');
  if (t.isEmpty) return null;
  t = t.contains('.') ? t.replaceAll(',', '') : t.replaceAll(',', '.');
  return double.tryParse(t) ?? double.nan;
}

/// Word soragnamasynyň sabit metinleri (programmanyň dilinde).
WordLabels wordLabels(AppLocalizations l) => WordLabels(
      title: l.wordTitle,
      project: l.procName,
      refNo: l.procRef,
      line: l.lineName,
      supplier: l.wordSupplier,
      version: l.wordVersion,
      date: l.wordDate,
      intro: l.wordIntro,
      placeholder: l.wordPlaceholder,
      unit: l.qaUnit,
      yesNo: l.wordYesNo,
      chooseOne: l.wordChooseOne,
      chooseMany: l.wordChooseMany,
      dateHint: l.wordDateHint,
      numberHint: l.wordNumberHint,
      required: l.qaRequired.toLowerCase(),
      extras: l.formExtras,
      noGroup: l.wordNoGroup,
    );

/// Raporların sabit metinleri ve biçimlendiricileri (programmanyň dilinde).
ReportText reportText(AppLocalizations l) => ReportText(
      project: l.procName,
      refNo: l.procRef,
      status: l.procStatus,
      deadline: l.procDeadline,
      company: l.procCompany,
      line: l.lineName,
      supplier: l.wordSupplier,
      version: l.wordVersion,
      date: l.wordDate,
      requirements: l.lineRequirements,
      capacityTarget: l.lineCapacity,
      budget: l.lineBudget,
      location: l.rpLocation,
      answersTitle: l.rpAnswersTitle,
      quoteTitle: l.cmpCommercial,
      decisionTitle: l.rpDecisionTitle,
      comparisonTitle: l.rpComparisonTitle,
      overview: l.rpOverview,
      question: l.cmpQuestion,
      answer: l.rpAnswer,
      note: l.answerNote,
      attachments: l.rpAttachments,
      documents: l.qtDocs,
      extras: l.formExtras,
      partial: l.cmpPartial,
      noGroup: l.wordNoGroup,
      missing: l.cmpMissing,
      notAsked: l.cmpNotAsked,
      candidates: l.rpCandidates,
      technical: l.rpTechnical,
      prices: l.rpPrices,
      capacity: l.rpCapacity,
      deliveryWarranty: l.rpDeliveryWarranty,
      methodology: l.rpMethodology,
      ranking: l.rpRanking,
      selected: l.rpSelected,
      finalTitle: l.rpFinal,
      totalScore: l.rpTotalScore,
      rank: l.rpRank,
      missingInfo: l.rpMissingInfo,
      offer: l.rpOffer,
      criterion: l.evCriterion,
      weight: l.evWeight,
      direction: l.rpDirection,
      higher: l.evDirHigher,
      lower: l.evDirLower,
      noData: l.rpNoData,
      noDecision: l.decNone,
      decision: l.decTitle,
      winnerBadge: l.decWinnerBadge,
      noQuote: l.cmpNoQuote,
      quoteNumber: l.qtNumber,
      quoteDate: l.qtDate,
      quoteValid: l.qtValid,
      quoteTotal: l.qtTotal,
      quoteItems: l.qtItems,
      payment: l.qtPayment,
      delivery: l.qtDelivery,
      warranty: l.qtWarranty,
      quoteNotes: l.qtNotes,
      strengths: l.decStrengths,
      weaknesses: l.decWeaknesses,
      decisionNotes: l.decNotes,
      history: l.decHistory,
      scoreIncomplete: l.decScoreIncomplete,
      evalIncomplete: l.evIncomplete,
      answerText: (q, a) => formAnswerText(l, q, a),
      money: formatMoney,
      formatDate: formatDate,
      item: (k) => quoteItemLabel(l, k),
      statusLabel: (s) => projectStatusLabel(l, s),
      photos: l.rpPhotos,
      videos: l.rpVideos,
      suppliersN: l.rpSuppliersN,
      scaleN: l.rpScaleN,
      decidedLines: l.rpDecidedLines,
      winner: l.decWinner,
      priceIn: l.cmpPriceIn,
      scoreLine: l.decScore,
      priceLine: l.decPrice,
      reopened: (date, reason) => l.decReopened(date, reason),
    );

/// Word'deki yer tutucu metni bütün arayüz dillerinde (cevap okunurken boş sayılır).
Set<String> wordPlaceholders() => {
      for (final c in const ['tk', 'ru']) lookupAppLocalizations(Locale(c)).wordPlaceholder,
    };

String importProblemText(AppLocalizations l, AnswerImport imp) => switch (imp.problem!) {
      ImportProblem.notDocx => l.errNotDocx,
      ImportProblem.unreadable => l.errUnreadable,
      ImportProblem.otherSupplier => l.errOtherSupplier(imp.otherSupplierName ?? '?'),
      ImportProblem.otherLine => l.errOtherLine,
      ImportProblem.unknownVersion => l.errUnknownVersion,
      ImportProblem.noQuestions => l.errNoQuestions,
      ImportProblem.locked => l.errLocked,
    };

/// Tam aktarım hatası; [app] diğer telefonun uygulama sürümü.
String transferErrorText(AppLocalizations l, TransferError e, String? app) => switch (e) {
      TransferError.unreachable => l.trErrUnreachable,
      TransferError.auth => l.trErrAuth,
      TransferError.expired => l.trErrExpired,
      TransferError.updateSender => l.trErrUpdateSender(app ?? '?'),
      TransferError.updateReceiver => l.trErrUpdateReceiver(app ?? '?'),
      TransferError.noSpace => l.trErrNoSpace,
      TransferError.integrity => l.trErrIntegrity,
      TransferError.invalidData => l.trErrInvalid,
      TransferError.replaceFailed => l.trErrReplace,
      TransferError.cancelled => l.trErrCancelled,
    };

/// Şehir sıralı planda her şehrin ilk durağına başlık: «2 · Pekin · 18.12–19.12» (tarih yoksa yalnız ad).
/// Anahtar: durağın yer kimliği.
Map<String, String> stageSections(RoutePlan plan, TripSettings trip) {
  final out = <String, String>{};
  String day(int i) {
    final d = DateTime(trip.startDate!.year, trip.startDate!.month, trip.startDate!.day + i);
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
  }

  final days = plan.days;
  for (var i = 0; i < days.length; i++) {
    final st = days[i].stage;
    if (st == null || st >= trip.stages.length || days[i].stops.isEmpty) continue;
    if (i > 0 && days[i - 1].stage == st) continue;
    var last = i;
    while (last + 1 < days.length && days[last + 1].stage == st) {
      last++;
    }
    final dates = trip.startDate == null
        ? ''
        : ' · ${day(days[i].dayIndex)}${last == i ? '' : '–${day(days[last].dayIndex)}'}';
    out[days[i].stops.first.placeId] = '${st + 1} · ${trip.stages[st].name}$dates';
  }
  return out;
}
