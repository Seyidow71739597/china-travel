import 'leg.dart';
import 'plan_codes.dart';
import 'travel_mode.dart';

/// Bir durağın neden bu sırada olduğu. Metin `labels.dart` içinde.
enum StopReason { nearestToYou, firstInList, nearestNext, next, firstDestination }

/// Plan ayarları.
class PlanSettings {
  final TravelMode mode;

  /// Günlük gezme saati; null = hepsi tek gün.
  final double? dailyHours;

  /// Günün başladığı dakika (540 = 09:00).
  final int dayStartMinute;

  const PlanSettings({
    this.mode = TravelMode.driving,
    this.dailyHours,
    this.dayStartMinute = 540,
  });

  PlanSettings copyWith({TravelMode? mode, double? dailyHours, bool clearDailyHours = false, int? dayStartMinute}) =>
      PlanSettings(
        mode: mode ?? this.mode,
        dailyHours: clearDailyHours ? null : (dailyHours ?? this.dailyHours),
        dayStartMinute: dayStartMinute ?? this.dayStartMinute,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'dailyHours': dailyHours,
        'dayStartMinute': dayStartMinute,
      };

  factory PlanSettings.fromJson(Map<String, dynamic> j) => PlanSettings(
        mode: TravelMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => TravelMode.driving),
        dailyHours: (j['dailyHours'] as num?)?.toDouble(),
        dayStartMinute: (j['dayStartMinute'] as num?)?.toInt() ?? 540,
      );
}

class PlannedStop {
  final String placeId;
  final StopReason reason;

  /// Önceki duraktan (ya da başlangıçtan) buraya yol.
  final Leg legFromPrev;
  final int arriveMinute;
  final int leaveMinute;

  const PlannedStop({
    required this.placeId,
    required this.reason,
    required this.legFromPrev,
    required this.arriveMinute,
    required this.leaveMinute,
  });

  Map<String, dynamic> toJson() => {
        'placeId': placeId,
        'reason': reason.name,
        'legFromPrev': legFromPrev.toJson(),
        'arriveMinute': arriveMinute,
        'leaveMinute': leaveMinute,
      };

  factory PlannedStop.fromJson(Map<String, dynamic> j) => PlannedStop(
        placeId: j['placeId'] as String,
        reason: StopReason.values.firstWhere((r) => r.name == j['reason'], orElse: () => StopReason.next),
        legFromPrev: Leg.fromJson(j['legFromPrev'] as Map<String, dynamic>),
        arriveMinute: (j['arriveMinute'] as num).toInt(),
        leaveMinute: (j['leaveMinute'] as num).toInt(),
      );
}

class DayPlan {
  final int dayIndex;
  final List<PlannedStop> stops;

  /// Gezi şehri sırası ([TripSettings.stages] indeksi); şehir sırası yoksa null.
  final int? stage;

  const DayPlan({required this.dayIndex, required this.stops, this.stage});

  Map<String, dynamic> toJson() => {
        'dayIndex': dayIndex,
        'stops': stops.map((s) => s.toJson()).toList(),
        if (stage != null) 'stage': stage,
      };

  factory DayPlan.fromJson(Map<String, dynamic> j) => DayPlan(
        dayIndex: (j['dayIndex'] as num).toInt(),
        stops: ((j['stops'] as List?) ?? const [])
            .map((e) => PlannedStop.fromJson(e as Map<String, dynamic>))
            .toList(),
        stage: (j['stage'] as num?)?.toInt(),
      );
}

class RoutePlan {
  /// Başlangıç noktası (telefonun konumu, GCJ-02); null = listenin ilk yeri.
  final LatLng? start;
  final List<DayPlan> days;
  final List<PlanWarning> warnings;
  final DateTime createdAt;
  final PlanSettings settings;

  const RoutePlan({
    required this.start,
    required this.days,
    required this.warnings,
    required this.createdAt,
    required this.settings,
  });

  Map<String, dynamic> toJson() => {
        'start': start == null ? null : [start!.$1, start!.$2],
        'days': days.map((d) => d.toJson()).toList(),
        'warnings': warnings.map((w) => w.name).toList(),
        'createdAt': createdAt.toIso8601String(),
        'settings': settings.toJson(),
      };

  factory RoutePlan.fromJson(Map<String, dynamic> j) {
    final s = j['start'] as List?;
    return RoutePlan(
      start: s == null ? null : ((s[0] as num).toDouble(), (s[1] as num).toDouble()),
      days: ((j['days'] as List?) ?? const [])
          .map((e) => DayPlan.fromJson(e as Map<String, dynamic>))
          .toList(),
      warnings: enumListFromJson(PlanWarning.values, j['warnings']),
      createdAt: DateTime.parse(j['createdAt'] as String),
      settings: PlanSettings.fromJson((j['settings'] as Map<String, dynamic>?) ?? const {}),
    );
  }
}
