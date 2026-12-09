import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/travel_mode.dart';
import 'package:travel_planner/services/nav_links.dart';

void main() {
  List<LatLng> pts(int n) => [for (var i = 1; i <= n; i++) (30.0 + i / 100, 120.0)];
  String c(double lat) => '${lat.toStringAsFixed(6)},120.000000';

  test('başlangıç + 3 durak: origin, waypoints, destination', () {
    final urls = dayRouteUrls((30.0, 120.0), pts(3), TravelMode.driving);
    expect(urls, [
      'https://www.google.com/maps/dir/?api=1&origin=${c(30)}'
          '&destination=${c(30.03)}&waypoints=${c(30.01)}%7C${c(30.02)}&travelmode=driving'
    ]);
  });

  test('başlangıç yok: ilk durak origin olur; tek durak → yalnızca destination', () {
    expect(dayRouteUrls(null, pts(2), TravelMode.walking).single,
        'https://www.google.com/maps/dir/?api=1&origin=${c(30.01)}&destination=${c(30.02)}&travelmode=walking');
    expect(dayRouteUrls(null, pts(1), TravelMode.driving).single,
        'https://www.google.com/maps/dir/?api=1&destination=${c(30.01)}&travelmode=driving');
    expect(dayRouteUrls(null, const [], TravelMode.driving), isEmpty);
  });

  test('9 ara duraktan fazlası parçalara bölünür, her parça öncekinin sonundan başlar', () {
    final urls = dayRouteUrls((30.0, 120.0), pts(15), TravelMode.driving);
    expect(urls.length, 2);
    expect(urls[0], contains('origin=${c(30)}'));
    expect(urls[0], contains('destination=${c(30.10)}'));
    expect('%7C'.allMatches(urls[0]).length, 8);
    expect(urls[1], contains('origin=${c(30.10)}'));
    expect(urls[1], contains('destination=${c(30.15)}'));
  });

  test('websiteUri: şemasız linke https eklenir, boş/bozuk → null', () {
    expect(websiteUri('yiwu.cn').toString(), 'https://yiwu.cn');
    expect(websiteUri(' http://a.com/x ').toString(), 'http://a.com/x');
    expect(websiteUri('https://b.com').toString(), 'https://b.com');
    expect(websiteUri(''), isNull);
    expect(websiteUri('   '), isNull);
    expect(websiteUri('bir şey yaz'), isNull);
  });
}
