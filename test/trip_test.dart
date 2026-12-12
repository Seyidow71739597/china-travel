import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/trip.dart';
import 'package:travel_planner/services/airports.dart';
import 'package:travel_planner/services/storage.dart';

void main() {
  test('TripSettings JSON gidiş-dönüş ve varsayılanlar', () {
    const t = TripSettings(
        arrivalName: 'Guangzhou Baiyun', arrivalCode: 'CAN', arrival: (23.39, 113.30),
        firstDestinationId: 'H1', setupCompleted: true);
    final back = TripSettings.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>);
    expect(back.arrivalName, 'Guangzhou Baiyun');
    expect(back.arrivalCode, 'CAN');
    expect(back.arrival, (23.39, 113.30));
    expect(back.firstDestinationId, 'H1');
    expect(back.setupCompleted, isTrue);
    const empty = TripSettings();
    expect(empty.arrival, isNull);
    expect(empty.setupCompleted, isFalse);
    expect(TripSettings.fromJson(empty.toJson()).arrival, isNull);
    expect(t.copyWith(clearFirstDestination: true).firstDestinationId, isNull);
  });

  test('elle başlangıç: JSON gidiş-dönüş ve temizleme', () {
    const t = TripSettings(manualStart: (29.3, 120.1), manualStartName: 'Ofis');
    final back = TripSettings.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>);
    expect(back.manualStart, (29.3, 120.1));
    expect(back.manualStartName, 'Ofis');
    final cleared = back.copyWith(clearManualStart: true);
    expect(cleared.manualStart, isNull);
    expect(cleared.manualStartName, '');
    expect(const TripSettings().manualStart, isNull);
  });

  test('havalimanı arama: ad, şehir, kod; büyük-küçük harf fark etmez', () {
    expect(searchAirports('guang').map((a) => a.code), contains('CAN'));
    expect(searchAirports('PVG').single.name, contains('Pudong'));
    expect(searchAirports('shanghai').map((a) => a.code).toSet(), {'PVG', 'SHA'});
    expect(searchAirports('  ').length, kAirports.length);
    expect(searchAirports('zzzz'), isEmpty);
    expect(kAirports.length, greaterThanOrEqualTo(30));
    for (final a in kAirports) {
      expect(a.lat, inInclusiveRange(18, 54));
      expect(a.lng, inInclusiveRange(73, 135));
    }
  });

  test('Storage: trip kaydı', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Storage();
    expect((await s.loadTrip()).setupCompleted, isFalse);
    await s.saveTrip(const TripSettings(arrivalName: 'X', arrival: (30.0, 120.0), setupCompleted: true));
    final t = await s.loadTrip();
    expect(t.arrivalName, 'X');
    expect(t.setupCompleted, isTrue);
  });
}
