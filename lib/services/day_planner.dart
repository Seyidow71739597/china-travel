import 'route_optimizer.dart';

/// Optimum sıradaki durakları günlere böler.
///
/// Matris indeksleri: 0 = otel (ya da otel yoksa sanal nokta, tüm maliyetleri 0).
class DayPlanner {
  /// [order]: ziyaret sırası (0 hariç düğüm indeksleri).
  /// [costSec]: saniye cinsinden süre matrisi.
  /// [visitMin]: düğüm indeksine göre ziyaret süresi (dakika); [0] kullanılmaz.
  /// [dailyLimitMin]: null ise hepsi tek güne konur.
  static List<List<int>> split({
    required List<int> order,
    required List<List<num>> costSec,
    required List<int> visitMin,
    required double? dailyLimitMin,
    required bool hasHotel,
    required bool returnToHotel,
  }) {
    if (order.isEmpty) return const [];
    if (dailyLimitMin == null) {
      return [List.of(order)];
    }
    final backHome = hasHotel && returnToHotel;
    final days = <List<int>>[];
    var cur = <int>[];
    var used = 0.0;
    var prev = 0;

    for (final node in order) {
      var travel = cur.isEmpty ? (hasHotel ? costSec[0][node] / 60 : 0.0) : costSec[prev][node] / 60;
      final back = backHome ? costSec[node][0] / 60 : 0.0;
      if (cur.isNotEmpty && used + travel + visitMin[node] + back > dailyLimitMin) {
        days.add(cur);
        cur = <int>[];
        used = 0;
        travel = hasHotel ? costSec[0][node] / 60 : 0.0;
      }
      // Tek başına sığmayan durak yine de kendi gününe konur.
      cur.add(node);
      used += travel + visitMin[node];
      prev = node;
    }
    if (cur.isNotEmpty) days.add(cur);

    // Otel varsa her günü kendi içinde yeniden sırala (gün turu otelden başlar).
    if (hasHotel) {
      return [
        for (final day in days) _reorderDay(day, costSec, backHome),
      ];
    }
    return days;
  }

  static List<int> _reorderDay(List<int> day, List<List<num>> c, bool ret) {
    if (day.length <= 1) return day;
    final nodes = [0, ...day];
    final sub = [
      for (final a in nodes) [for (final b in nodes) c[a][b]],
    ];
    final local = RouteOptimizer.solve(sub, returnToStart: ret);
    return [for (final i in local) nodes[i]];
  }
}
