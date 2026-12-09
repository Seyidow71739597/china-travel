import 'dart:typed_data';

/// Gezgin satıcı problemi (TSP) çözücüsü.
///
/// [cost] kare matris; 0 numaralı düğüm başlangıçtır (otel ya da sanal nokta).
/// Dönen liste 1..n-1 düğümlerinin ziyaret sırasıdır (0 dahil değil).
/// Matris simetrik olmak zorunda değil (A→B ile B→A farklı olabilir).
class RouteOptimizer {
  /// Bu sayıya kadar (başlangıç hariç) yer için kesin en iyi sonuç hesaplanır.
  static const exactLimit = 15;

  static List<int> solve(List<List<num>> cost, {bool returnToStart = false}) {
    final n = cost.length;
    if (n <= 1) return const [];
    if (n == 2) return const [1];
    if (n - 1 <= exactLimit) return _heldKarp(cost, returnToStart);
    return _heuristic(cost, returnToStart);
  }

  /// Verilen sıranın toplam maliyeti.
  static double routeCost(List<List<num>> cost, List<int> order,
      {bool returnToStart = false}) {
    if (order.isEmpty) return 0;
    var total = cost[0][order.first].toDouble();
    for (var i = 0; i + 1 < order.length; i++) {
      total += cost[order[i]][order[i + 1]];
    }
    if (returnToStart) total += cost[order.last][0];
    return total;
  }

  /// Held–Karp dinamik programlama: O(2^m · m²), m ≤ 15 için telefonda < 1 sn.
  static List<int> _heldKarp(List<List<num>> c, bool ret) {
    final m = c.length - 1;
    final full = 1 << m;
    final dp = Float64List(full * m)..fillRange(0, full * m, double.infinity);
    final parent = Int8List(full * m)..fillRange(0, full * m, -1);

    for (var j = 0; j < m; j++) {
      dp[(1 << j) * m + j] = c[0][j + 1].toDouble();
    }
    for (var mask = 1; mask < full; mask++) {
      for (var j = 0; j < m; j++) {
        if ((mask & (1 << j)) == 0) continue;
        final cur = dp[mask * m + j];
        if (cur == double.infinity) continue;
        final row = c[j + 1];
        for (var k = 0; k < m; k++) {
          if ((mask & (1 << k)) != 0) continue;
          final nm = mask | (1 << k);
          final v = cur + row[k + 1];
          if (v < dp[nm * m + k]) {
            dp[nm * m + k] = v;
            parent[nm * m + k] = j;
          }
        }
      }
    }

    final fm = full - 1;
    var best = double.infinity;
    var last = 0;
    for (var j = 0; j < m; j++) {
      final v = dp[fm * m + j] + (ret ? c[j + 1][0] : 0);
      if (v < best) {
        best = v;
        last = j;
      }
    }

    final order = <int>[];
    var mask = fm;
    var j = last;
    while (j != -1) {
      order.add(j + 1);
      final p = parent[mask * m + j];
      mask &= ~(1 << j);
      j = p;
    }
    return order.reversed.toList();
  }

  /// Büyük listeler için: en yakın komşu + 2-opt + or-opt iyileştirme.
  static List<int> _heuristic(List<List<num>> c, bool ret) {
    final n = c.length;
    // En yakın komşu
    final visited = List<bool>.filled(n, false)..[0] = true;
    final order = <int>[];
    var cur = 0;
    for (var step = 1; step < n; step++) {
      var best = -1;
      var bestCost = double.infinity;
      for (var k = 1; k < n; k++) {
        if (!visited[k] && c[cur][k] < bestCost) {
          bestCost = c[cur][k].toDouble();
          best = k;
        }
      }
      visited[best] = true;
      order.add(best);
      cur = best;
    }

    var bestCost = routeCost(c, order, returnToStart: ret);
    var improved = true;
    var rounds = 0;
    while (improved && rounds++ < 200) {
      improved = false;

      // 2-opt: bir parçayı ters çevir
      for (var i = 0; i < order.length - 1; i++) {
        for (var k = i + 1; k < order.length; k++) {
          final cand = [
            ...order.sublist(0, i),
            ...order.sublist(i, k + 1).reversed,
            ...order.sublist(k + 1),
          ];
          final v = routeCost(c, cand, returnToStart: ret);
          if (v + 1e-9 < bestCost) {
            order
              ..clear()
              ..addAll(cand);
            bestCost = v;
            improved = true;
          }
        }
      }

      // or-opt: 1–3 duraklık bir parçayı başka yere taşı
      for (var len = 1; len <= 3; len++) {
        for (var i = 0; i + len <= order.length; i++) {
          final seg = order.sublist(i, i + len);
          final rest = [...order.sublist(0, i), ...order.sublist(i + len)];
          for (var pos = 0; pos <= rest.length; pos++) {
            if (pos == i) continue;
            final cand = [...rest.sublist(0, pos), ...seg, ...rest.sublist(pos)];
            final v = routeCost(c, cand, returnToStart: ret);
            if (v + 1e-9 < bestCost) {
              order
                ..clear()
                ..addAll(cand);
              bestCost = v;
              improved = true;
              break;
            }
          }
        }
      }
    }
    return order;
  }
}
