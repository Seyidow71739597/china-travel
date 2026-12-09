import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/map_layer.dart';
import 'package:travel_planner/ui/map/map_points.dart';

void main() {
  const beijing = (39.9087, 116.3975);

  test('normal görünümde nokta değişmez', () {
    expect(displayPoint(beijing, MapLayer.normal), beijing);
    expect(storedPoint(beijing, MapLayer.normal), beijing);
  });

  test('uyduda WGS-84e çevrilir, geri dönüş aynı noktayı verir', () {
    final shown = displayPoint(beijing, MapLayer.satellite);
    expect((shown.$1 - beijing.$1).abs() + (shown.$2 - beijing.$2).abs(), greaterThan(0.001));
    final back = storedPoint(shown, MapLayer.satellite);
    expect(back.$1, closeTo(beijing.$1, 1e-5));
    expect(back.$2, closeTo(beijing.$2, 1e-5));
  });
}
