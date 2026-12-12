import '../models/leg.dart';
import '../models/place.dart';
import '../models/plan.dart';
import '../models/plan_codes.dart';
import '../models/trip.dart';
import 'day_planner.dart';
import 'estimator.dart';
import 'geo.dart';
import 'leg_cache.dart';
import 'route_client.dart';
import 'route_optimizer.dart';

/// Hata → uyarı kodu.
PlanWarning warningFor(Object e) {
  if (e is RouteException) {
    return e.isQuota ? PlanWarning.quotaExceeded : PlanWarning.apiError;
  }
  return PlanWarning.connectionError;
}

/// Yerleri telefonun konumundan (yoksa listenin ilk yerinden) başlayarak sıralar,
/// günlere böler, her durağa neden kodu ve yol çizgisi ekler.
class RoutePlanner {
  RoutePlanner({required this.client, required this.cache});

  /// Google Routes ya da OpenRouteService; null = kuş uçuşu tahmin.
  final RouteClient? client;
  final LegCache cache;

  /// Google matrisinin en fazla nokta sayısı.
  static const _matrixLimit = 25;

  /// Konum yokken sanal başlangıçtan ilk yer dışındakilere maliyet.
  static const _blocked = 1e9;

  /// [fallbackStart]: konum yoksa ya da Çin dışındaysa başlangıç (varış havalimanı).
  /// [firstId]: listede varsa zorunlu ilk durak (ilk hedef).
  /// [inChina]: konum (GCJ-02) Çin içinde mi; verilmezse kaba dikdörtgen.
  /// [stages]: şehir sırası; boş değilse her yer en yakın şehre düşer, şehirler bu sırayla gezilir
  /// ([firstId] o zaman kullanılmaz). [startDate]/[endDate]: son gün bitişi geçerse uyarı.
  Future<RoutePlan> plan(List<Place> places, LatLng? start, PlanSettings s,
      {LatLng? fallbackStart,
      String? firstId,
      bool Function(LatLng gcj)? inChina,
      List<TripStage> stages = const [],
      DateTime? startDate,
      DateTime? endDate}) async {
    if (places.isEmpty) throw ArgumentError('places empty');
    final warnings = <PlanWarning>[];
    final isInside = inChina ?? (p) => !CoordTransform.outOfChina(p.$1, p.$2);
    final outside = start != null && !isInside(start);
    if (start == null || outside) {
      if (fallbackStart != null) {
        start = fallbackStart;
        warnings.add(PlanWarning.startAirport);
      } else {
        // Henüz Çin'de değilsiniz (ör. evde deneme): konumdan başlamak anlamsız.
        start = null;
        warnings.add(outside ? PlanWarning.farFromStart : PlanWarning.noLocation);
      }
    }
    if (client == null) warnings.add(PlanWarning.noApiKey);

    final days = stages.isEmpty
        ? await _block(places, start, s, warnings, firstId: firstId)
        : await _stages(places, start, s, warnings, stages);
    if (startDate != null && endDate != null && days.isNotEmpty) {
      final last = DateTime(startDate.year, startDate.month, startDate.day + days.length - 1);
      if (last.isAfter(endDate)) warnings.add(PlanWarning.beyondEndDate);
    }
    await cache.save();

    return RoutePlan(
      start: start,
      days: days,
      warnings: warnings.toSet().toList(),
      createdAt: DateTime.now(),
      settings: s,
    );
  }

  /// Bundan uzun geçiş uçuş sayılır (yalnız şehir sıralı planda).
  static const _flightM = 300000;
  static const _defaultStageHours = 8.0;

  Future<List<DayPlan>> _stages(
      List<Place> places, LatLng? start, PlanSettings s, List<PlanWarning> warnings, List<TripStage> stages) async {
    final groups = [for (final _ in stages) <Place>[]];
    for (final p in places) {
      var best = 0;
      var bestM = double.infinity;
      for (final (i, st) in stages.indexed) {
        final m = haversineMeters(p.lat, p.lng, st.point.$1, st.point.$2);
        if (m < bestM) (best, bestM) = (i, m);
      }
      groups[best].add(p);
    }
    // Şehir gezisi günlere bölünmeli: ayar yoksa günde 8 saat.
    if (s.dailyHours == null) s = s.copyWith(dailyHours: _defaultStageHours);
    final days = <DayPlan>[];
    var from = start;
    for (final (i, group) in groups.indexed) {
      if (group.isEmpty) continue;
      days.addAll(await _block(group, from, s, warnings,
          stage: i, dayOffset: days.length, flights: true, fromPlace: days.isNotEmpty));
      final last = places.firstWhere((p) => p.id == days.last.stops.last.placeId);
      from = (last.lat, last.lng);
    }
    return days;
  }

  /// [places]'ı [start]'tan başlayarak sıralar ve günlere böler.
  Future<List<DayPlan>> _block(List<Place> places, LatLng? start, PlanSettings s, List<PlanWarning> warnings,
      {String? firstId, int? stage, int dayOffset = 0, bool flights = false, bool fromPlace = false}) async {
    final pts = [for (final p in places) (p.lat, p.lng)];
    final real = await _matrix([if (start != null) start, ...pts], s, warnings);

    // Düğüm 0 = başlangıç. Zorunlu ilk durak: ilk hedef, yoksa (konum da yoksa) listenin ilki.
    final n = places.length + 1;
    final firstIdx = places.indexWhere((p) => p.id == firstId);
    final forced = firstIdx >= 0 ? firstIdx + 1 : (start == null ? 1 : null);
    final cost = List.generate(n, (_) => List<num>.filled(n, 0));
    for (var i = 1; i < n; i++) {
      for (var j = 1; j < n; j++) {
        cost[i][j] = start != null ? real[i][j] : real[i - 1][j - 1];
      }
      final fromStart = start != null ? real[0][i] : 0;
      cost[0][i] = forced == null || forced == i ? fromStart : _blocked;
    }

    final order = RouteOptimizer.solve(cost);
    final dayNodes = DayPlanner.split(
      order: order,
      costSec: cost,
      visitMin: [0, for (final p in places) p.visitMinutes],
      dailyLimitMin: s.dailyHours == null ? null : s.dailyHours! * 60,
      hasHotel: false,
      returnToHotel: false,
    );

    final days = <DayPlan>[];
    var prev = 0;
    final visited = <int>{};
    for (var d = 0; d < dayNodes.length; d++) {
      var clock = s.dayStartMinute;
      final stops = <PlannedStop>[];
      for (final node in dayNodes[d]) {
        final place = places[node - 1];
        final reason = prev == 0 && node == firstIdx + 1
            ? StopReason.firstDestination
            : _reason(prev, node, start != null, cost, visited, n, fromPlace: fromPlace);
        final from = prev == 0 ? start : pts[prev - 1];
        final to = pts[node - 1];
        final leg = from == null
            ? const Leg(durationSec: 0, distanceM: 0)
            : flights && haversineMeters(from.$1, from.$2, to.$1, to.$2) > _flightM
                ? Estimator.flight(from, to)
                : await _leg(from, to, s, warnings);
        final arrive = clock + leg.minutes;
        final leave = arrive + place.visitMinutes;
        stops.add(PlannedStop(
          placeId: place.id,
          reason: reason,
          legFromPrev: leg,
          arriveMinute: arrive,
          leaveMinute: leave,
        ));
        clock = leave;
        visited.add(node);
        prev = node;
      }
      days.add(DayPlan(dayIndex: dayOffset + d, stops: stops, stage: stage));
    }
    return days;
  }

  /// [fromPlace]: başlangıç önceki şehrin son yeri (telefon değil).
  StopReason _reason(int prev, int node, bool hasStart, List<List<num>> cost, Set<int> visited, int n,
      {bool fromPlace = false}) {
    if (prev == 0 && !hasStart) return StopReason.firstInList;
    var best = double.infinity;
    for (var k = 1; k < n; k++) {
      if (k == prev || visited.contains(k)) continue;
      if (cost[prev][k] < best) best = cost[prev][k].toDouble();
    }
    final nearest = cost[prev][node] <= best;
    if (prev == 0 && !fromPlace) return nearest ? StopReason.nearestToYou : StopReason.next;
    return nearest ? StopReason.nearestNext : StopReason.next;
  }

  /// Saniye matrisi; eksik çiftler tahminle doldurulur.
  Future<List<List<num>>> _matrix(List<LatLng> pts, PlanSettings s, List<PlanWarning> warnings) async {
    List<List<(int, int)?>>? g;
    if (client != null && pts.length <= _matrixLimit) {
      try {
        g = await client!.routeMatrix(pts, s.mode);
      } catch (e) {
        warnings.add(warningFor(e));
      }
    }
    return [
      for (var i = 0; i < pts.length; i++)
        [
          for (var j = 0; j < pts.length; j++)
            i == j ? 0 : (g?[i][j]?.$1 ?? Estimator.estimate(pts[i], pts[j], s.mode).durationSec)
        ]
    ];
  }

  Future<Leg> _leg(LatLng a, LatLng b, PlanSettings s, List<PlanWarning> warnings) async {
    final cached = cache.get(s.mode, a, b);
    if (cached != null) return cached;
    if (client != null) {
      try {
        final leg = await client!.route(a, b, s.mode);
        cache.put(s.mode, a, b, leg);
        return leg;
      } catch (e) {
        warnings.add(warningFor(e));
      }
    }
    return Estimator.estimate(a, b, s.mode);
  }
}
