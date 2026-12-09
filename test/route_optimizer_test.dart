import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/day_planner.dart';
import 'package:travel_planner/services/route_optimizer.dart';

List<List<num>> _euclid(List<Point<double>> pts) => [
      for (final a in pts) [for (final b in pts) a.distanceTo(b)],
    ];

/// Tüm permütasyonları deneyen kaba kuvvet (küçük n için doğrulama).
double _bruteForce(List<List<num>> c, bool ret) {
  final nodes = List.generate(c.length - 1, (i) => i + 1);
  var best = double.infinity;
  void perm(List<int> cur, List<int> rest) {
    if (rest.isEmpty) {
      best = min(best, RouteOptimizer.routeCost(c, cur, returnToStart: ret));
      return;
    }
    for (var i = 0; i < rest.length; i++) {
      perm([...cur, rest[i]], [...rest]..removeAt(i));
    }
  }

  perm([], nodes);
  return best;
}

void main() {
  test('çizgi üzerindeki noktaları sırayla gezer', () {
    final pts = [0.0, 5.0, 1.0, 4.0, 2.0, 3.0].map((x) => Point(x, 0.0)).toList();
    final order = RouteOptimizer.solve(_euclid(pts));
    expect(order, [2, 4, 5, 3, 1]); // x: 1,2,3,4,5
  });

  test('Held-Karp kaba kuvvetle aynı sonucu verir (asimetrik matris)', () {
    final rnd = Random(42);
    for (var trial = 0; trial < 20; trial++) {
      final n = 2 + rnd.nextInt(7);
      final c = List.generate(
          n, (i) => List<num>.generate(n, (j) => i == j ? 0 : rnd.nextInt(100)));
      for (final ret in [false, true]) {
        final order = RouteOptimizer.solve(c, returnToStart: ret);
        expect(order.toSet().length, n - 1);
        expect(RouteOptimizer.routeCost(c, order, returnToStart: ret),
            closeTo(_bruteForce(c, ret), 1e-9));
      }
    }
  });

  test('büyük listelerde sezgisel çözüm geçerli bir sıra üretir', () {
    final rnd = Random(7);
    final pts = List.generate(30, (_) => Point(rnd.nextDouble() * 100, rnd.nextDouble() * 100));
    final c = _euclid(pts);
    final order = RouteOptimizer.solve(c, returnToStart: true);
    expect(order.toSet(), Set.of(List.generate(29, (i) => i + 1)));

    // En yakın komşudan kötü olmamalı
    final naive = List.generate(29, (i) => i + 1);
    expect(RouteOptimizer.routeCost(c, order, returnToStart: true),
        lessThanOrEqualTo(RouteOptimizer.routeCost(c, naive, returnToStart: true)));
  });

  test('15 yer kesin çözümde makul sürede biter', () {
    final rnd = Random(1);
    final pts = List.generate(16, (_) => Point(rnd.nextDouble() * 100, rnd.nextDouble() * 100));
    final sw = Stopwatch()..start();
    final order = RouteOptimizer.solve(_euclid(pts));
    expect(order.length, 15);
    expect(sw.elapsed.inSeconds, lessThan(10));
  });

  test('günlere bölme süre sınırına uyar', () {
    // Otel 0; her yer otele 30 dk, birbirine 10 dk; her ziyaret 120 dk.
    const n = 7;
    final c = List.generate(
        n, (i) => List<num>.generate(n, (j) => i == j ? 0 : (i == 0 || j == 0 ? 1800 : 600)));
    final days = DayPlanner.split(
      order: [1, 2, 3, 4, 5, 6],
      costSec: c,
      visitMin: [0, 120, 120, 120, 120, 120, 120],
      dailyLimitMin: 8 * 60,
      hasHotel: true,
      returnToHotel: true,
    );
    // 30 + 120 + 10 + 120 + 10 + 120 + 30 = 440 ≤ 480 → günde 3 yer
    expect(days.length, 2);
    expect(days.expand((d) => d).toSet(), {1, 2, 3, 4, 5, 6});
    expect(days.every((d) => d.length == 3), isTrue);
  });

  test('tek gün modunda bölme yapılmaz', () {
    final days = DayPlanner.split(
      order: [3, 1, 2],
      costSec: List.generate(4, (_) => List<num>.filled(4, 600)),
      visitMin: [0, 600, 600, 600],
      dailyLimitMin: null,
      hasHotel: false,
      returnToHotel: false,
    );
    expect(days, [
      [3, 1, 2]
    ]);
  });
}
