import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/services/polyline.dart';

void main() {
  test('decodeGooglePolyline Google örneğini çözer', () {
    final pts = decodeGooglePolyline(r'_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(pts.length, 3);
    expect(pts[0].$1, closeTo(38.5, 1e-6));
    expect(pts[0].$2, closeTo(-120.2, 1e-6));
    expect(pts[1].$1, closeTo(40.7, 1e-6));
    expect(pts[1].$2, closeTo(-120.95, 1e-6));
    expect(pts[2].$1, closeTo(43.252, 1e-6));
    expect(pts[2].$2, closeTo(-126.453, 1e-6));
    expect(decodeGooglePolyline(''), isEmpty);
  });

  test('simplifyPolyline en fazla 200 nokta, uçlar korunur', () {
    final pts = [for (var i = 0; i < 1000; i++) (i.toDouble(), 0.0)];
    final s = simplifyPolyline(pts);
    expect(s.length, lessThanOrEqualTo(200));
    expect(s.first, pts.first);
    expect(s.last, pts.last);
    final few = [(1.0, 1.0), (2.0, 2.0)];
    expect(simplifyPolyline(few), few);
  });
}
