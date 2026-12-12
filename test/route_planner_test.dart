import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/plan.dart';
import 'package:travel_planner/models/plan_codes.dart';
import 'package:travel_planner/models/travel_mode.dart';
import 'package:travel_planner/models/trip.dart';
import 'package:travel_planner/services/google_client.dart';
import 'package:travel_planner/services/leg_cache.dart';
import 'package:travel_planner/services/ors_client.dart';
import 'package:travel_planner/services/route_planner.dart';

/// Noktalar arası süre: |enlem farkı| * 1000 saniye. Enlemler sıra ile ayrışır.
class FakeClient extends GoogleClient {
  FakeClient({this.matrixError}) : super(key: 'K');
  final Object? matrixError;
  int routeCalls = 0;

  @override
  Future<List<List<(int, int)?>>> routeMatrix(List<LatLng> pts, TravelMode mode) async {
    if (matrixError != null) throw matrixError!;
    return [
      for (final a in pts)
        [for (final b in pts) (((a.$1 - b.$1).abs() * 1000).round(), ((a.$1 - b.$1).abs() * 10000).round())]
    ];
  }

  @override
  Future<Leg> route(LatLng a, LatLng b, TravelMode mode) async {
    routeCalls++;
    return Leg(durationSec: ((a.$1 - b.$1).abs() * 1000).round(), distanceM: 1, polyline: [a, b]);
  }
}

Place p(String id, double lat, {int visit = 60}) =>
    Place(id: id, name: id, lat: lat, lng: 120.0, visitMinutes: visit);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // start 30.0; A 30.9, B 30.1, C 30.5 → en kısa: B, C, A
  final places = [p('A', 30.9), p('B', 30.1), p('C', 30.5)];

  test('konumdan başlar: en yakın ilk, sıra matrise göre, nedenler', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, (30.0, 120.0), const PlanSettings());
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(stops.map((s) => s.placeId), ['B', 'C', 'A']);
    expect(stops[0].reason, StopReason.nearestToYou);
    expect(stops[1].reason, StopReason.nearestNext);
    expect(stops[0].legFromPrev.durationSec, 100);
    expect(stops[0].legFromPrev.estimated, isFalse);
    expect(plan.start, (30.0, 120.0));
    expect(plan.warnings, isEmpty);
    // 09:00 + 100 sn ≈ 2 dk → 542, 60 dk ziyaret → 602
    expect(stops[0].arriveMinute, 542);
    expect(stops[0].leaveMinute, 602);
  });

  test('konum yok: ilk durak listenin ilki, firstInList, noLocation', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, null, const PlanSettings());
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(stops.first.placeId, 'A');
    expect(stops.first.reason, StopReason.firstInList);
    expect(stops.first.legFromPrev.durationSec, 0);
    expect(stops.map((s) => s.placeId).toSet(), {'A', 'B', 'C'});
    expect(stops.map((s) => s.placeId), ['A', 'C', 'B']);
    expect(plan.warnings, contains(PlanWarning.noLocation));
  });

  test('konum Çin dışındaysa kullanılmaz: firstInList, farFromStart', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, (37.95, 58.38), const PlanSettings()); // Aşgabat
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(plan.start, isNull);
    expect(stops.first.placeId, 'A');
    expect(stops.first.reason, StopReason.firstInList);
    expect(plan.warnings, contains(PlanWarning.farFromStart));
    expect(plan.warnings, isNot(contains(PlanWarning.noLocation)));
  });

  test('konum Çin içinde ama yerlerden çok uzaksa yine kullanılır (100 km sınırı yok)', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, (39.9, 116.4), const PlanSettings()); // Pekin, yerler ~1000 km
    expect(plan.start, (39.9, 116.4));
    expect(plan.warnings, isNot(contains(PlanWarning.farFromStart)));
    expect(plan.days.first.stops.first.reason, StopReason.nearestToYou);
  });

  test('konum yok, havalimanı var: havalimanından başlar, startAirport', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, null, const PlanSettings(), fallbackStart: (30.0, 120.0));
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(plan.start, (30.0, 120.0));
    expect(stops.map((s) => s.placeId), ['B', 'C', 'A']);
    expect(stops.first.reason, StopReason.nearestToYou);
    expect(stops.first.legFromPrev.durationSec, 100);
    expect(plan.warnings, contains(PlanWarning.startAirport));
    expect(plan.warnings, isNot(contains(PlanWarning.noLocation)));
  });

  test('konum Çin dışında, havalimanı var: havalimanından başlar', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, (37.95, 58.38), const PlanSettings(), fallbackStart: (30.0, 120.0));
    expect(plan.start, (30.0, 120.0));
    expect(plan.warnings, contains(PlanWarning.startAirport));
    expect(plan.warnings, isNot(contains(PlanWarning.farFromStart)));
  });

  test('konum dikdörtgen içinde ama gerçek sınır dışında: havalimanından', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache()).plan(
        places, (43.24, 76.89), const PlanSettings(), // Almatı
        fallbackStart: (30.0, 120.0),
        inChina: (p) => false);
    expect(plan.start, (30.0, 120.0));
    expect(plan.warnings, contains(PlanWarning.startAirport));
  });

  test('ilk hedef zorunlu ilk durak: firstDestination, sonrası en kısa', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, (30.0, 120.0), const PlanSettings(), firstId: 'A');
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(stops.map((s) => s.placeId), ['A', 'C', 'B']);
    expect(stops.first.reason, StopReason.firstDestination);
    expect(stops.first.legFromPrev.durationSec, 900);
  });

  test('ilk hedef, konum yok: yine ilk durak, yol 0', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, null, const PlanSettings(), firstId: 'C');
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(stops.first.placeId, 'C');
    expect(stops.first.reason, StopReason.firstDestination);
    expect(stops.first.legFromPrev.durationSec, 0);
  });

  test('ilk hedef listede yoksa (gidildi) yok sayılır', () async {
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(places, (30.0, 120.0), const PlanSettings(), firstId: 'X');
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(stops.map((s) => s.placeId), ['B', 'C', 'A']);
    expect(stops.first.reason, StopReason.nearestToYou);
  });

  test('client yok: tahmin, noApiKey', () async {
    final plan = await RoutePlanner(client: null, cache: LegCache())
        .plan(places, (30.0, 120.0), const PlanSettings());
    final stops = plan.days.expand((d) => d.stops).toList();
    expect(stops.length, 3);
    expect(stops.every((s) => s.legFromPrev.estimated), isTrue);
    expect(plan.warnings, contains(PlanWarning.noApiKey));
    expect(stops.first.placeId, 'B');
  });

  test('matris 429: quotaExceeded, plan yine dolu', () async {
    final plan = await RoutePlanner(client: FakeClient(matrixError: GoogleException(429)), cache: LegCache())
        .plan(places, (30.0, 120.0), const PlanSettings());
    expect(plan.warnings, contains(PlanWarning.quotaExceeded));
    expect(plan.days.expand((d) => d.stops).length, 3);
  });

  test('dailyHours 2, 4 × 60 dk → birden çok gün', () async {
    final four = [p('A', 30.1), p('B', 30.2), p('C', 30.3), p('D', 30.4)];
    final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
        .plan(four, (30.0, 120.0), const PlanSettings(dailyHours: 2));
    expect(plan.days.length, greaterThan(1));
    expect(plan.days[1].stops.first.arriveMinute, greaterThanOrEqualTo(540));
  });

  test('önbellek: ikinci planda route çağrılmaz', () async {
    final client = FakeClient();
    final cache = LegCache();
    final planner = RoutePlanner(client: client, cache: cache);
    await planner.plan(places, (30.0, 120.0), const PlanSettings());
    final first = client.routeCalls;
    await planner.plan(places, (30.0, 120.0), const PlanSettings());
    expect(first, 3);
    expect(client.routeCalls, 3);
  });

  test('ORS hataları da uyarı koduna çevrilir', () {
    expect(warningFor(OrsException(429)), PlanWarning.quotaExceeded);
    expect(warningFor(OrsException(403)), PlanWarning.apiError);
    expect(warningFor(Exception('x')), PlanWarning.connectionError);
  });

  test('boş liste → ArgumentError', () {
    expect(() => RoutePlanner(client: FakeClient(), cache: LegCache()).plan([], null, const PlanSettings()),
        throwsArgumentError);
  });

  group('şäher tertibi', () {
    // S1 ~40, S2 ~30 (≈1000 km aralyk). Ýerler iň ýakyn şähere düşýär.
    const s1 = TripStage(name: 'S1', point: (40.0, 120.0));
    const s2 = TripStage(name: 'S2', point: (30.0, 120.0));
    final mixed = [p('A', 30.9), p('B', 40.1), p('C', 30.1), p('D', 40.5)];

    test('şäherler berlen tertipde, içinde iň gysga; her şäher täze gün; 300 km-den uzak geçiş uçuş', () async {
      final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
          .plan(mixed, (45.0, 120.0), const PlanSettings(), stages: const [s1, s2]);
      expect(plan.days.map((d) => (d.stage, d.stops.map((x) => x.placeId).join())), [(0, 'DB'), (1, 'AC')]);
      final a = plan.days[1].stops.first;
      expect(a.legFromPrev.flight, isTrue);
      expect(a.legFromPrev.estimated, isTrue);
      expect(a.legFromPrev.distanceM, closeTo(1023000, 5000));
      // 3 sag + 1023 km / 700 km/sag ≈ 268 min; gün 09:00-da başlaýar
      expect(a.arriveMinute, closeTo(540 + 268, 2));
      expect(plan.days[1].stops[1].legFromPrev.flight, isFalse);
      expect(plan.days[0].stops.first.reason, StopReason.nearestToYou);
      expect(a.reason, StopReason.nearestNext, reason: 'öňki şäheriň soňky ýerinden');
      expect(plan.days[0].stops.first.legFromPrev.flight, isTrue, reason: 'başlangyçdan 500 km: uçuş');
    });

    test('ters tertip; ýeri ýok şäher geçilýär', () async {
      const empty = TripStage(name: 'E', point: (20.0, 100.0));
      final plan = await RoutePlanner(client: FakeClient(), cache: LegCache())
          .plan(mixed, (45.0, 120.0), const PlanSettings(), stages: const [s2, empty, s1]);
      expect(plan.days.map((d) => (d.stage, d.stops.map((x) => x.placeId).join())), [(0, 'AC'), (2, 'BD')]);
    });

    test('günlük sagat bar bolsa şäheriň içinde hem bölünýär', () async {
      final plan = await RoutePlanner(client: FakeClient(), cache: LegCache()).plan(
          [p('B', 40.1, visit: 200), p('D', 40.5, visit: 200)], (40.0, 120.0), const PlanSettings(dailyHours: 4),
          stages: const [s1]);
      expect(plan.days.map((d) => (d.dayIndex, d.stage, d.stops.length)), [(0, 0, 1), (1, 0, 1)]);
    });

    test('günlük sagat berilmedik bolsa şäher planynda gün 8 sagat', () async {
      final plan = await RoutePlanner(client: FakeClient(), cache: LegCache()).plan(
          [for (final x in ['P', 'Q', 'R']) p(x, 40.1, visit: 200)], (40.0, 120.0), const PlanSettings(),
          stages: const [s1]);
      expect(plan.days.map((d) => d.stops.length), [2, 1]);
    });

    test('soňky gün gutaryş senesinden geçse duýduryş', () async {
      Future<RoutePlan> run(DateTime end) => RoutePlanner(client: FakeClient(), cache: LegCache()).plan(
          mixed, (45.0, 120.0), const PlanSettings(),
          stages: const [s1, s2], startDate: DateTime(2026, 12, 16), endDate: end);
      expect((await run(DateTime(2026, 12, 16))).warnings, contains(PlanWarning.beyondEndDate));
      expect((await run(DateTime(2026, 12, 17))).warnings, isNot(contains(PlanWarning.beyondEndDate)));
    });
  });
}
