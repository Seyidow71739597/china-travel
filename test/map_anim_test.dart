import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/ui/map/map_anim.dart';

void main() {
  final pts = [for (var i = 0; i < 10; i++) i];

  test('partialPath: başta boş, sonda tam, arada baştan bir parça (en az 2 nokta)', () {
    expect(partialPath(pts, 0), isEmpty);
    expect(partialPath(pts, 1), pts);
    expect(partialPath(pts, 0.5), [0, 1, 2, 3, 4]);
    expect(partialPath(pts, 0.01), [0, 1]);
    expect(partialPath(const <int>[], 0.5), isEmpty);
  });

  test('metersPerPixel: ekvatorda zoom 0 ≈ 156 km, kuzeye ve yakına gidince küçülür', () {
    expect(metersPerPixel(0, 0), closeTo(156543, 1));
    expect(metersPerPixel(0, 1), closeTo(78271.5, 1));
    expect(metersPerPixel(60, 0), closeTo(78271.5, 1)); // cos 60 = 0.5
  });

  test('animStep: süreyi sabit sayıda adıma böler (her karede değil, adım değişince çizilir)', () {
    expect(animStep(0), 0);
    expect(animStep(1), kAnimSteps);
    expect(animStep(0.5), kAnimSteps ~/ 2);
  });
}
