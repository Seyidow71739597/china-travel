import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/attachment.dart';
import 'package:travel_planner/models/category.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/plan.dart';
import 'package:travel_planner/models/plan_codes.dart';
import 'package:travel_planner/models/travel_mode.dart';

Map<String, dynamic> roundTrip(Map<String, dynamic> j) =>
    jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  const place = Place(
    id: 'p1',
    name: 'Yiwu Bazar',
    address: 'Futian',
    lat: 29.33,
    lng: 120.1,
    category: PlaceCategory.bazaar,
    visitMinutes: 90,
    note: 'B girişi',
    website: 'https://yiwu.example.com',
    visited: true,
    photos: ['/a/1.jpg', '/a/2.jpg'],
    nameEn: 'Yiwu Market',
    nameZh: '义乌国际商贸城',
    addressEn: 'Futian Rd, Yiwu',
    addressZh: '义乌市福田路',
    phone: '+86 579 0000',
  );

  test('Place JSON gidiş-dönüş', () {
    final back = Place.fromJson(roundTrip(place.toJson()));
    expect(back.toJson(), place.toJson());
  });

  test('Place varsayılanları ve bilinmeyen kategori', () {
    final p = Place.fromJson({'id': 'x', 'name': 'A', 'lat': 1, 'lng': 2, 'category': 'zoo'});
    expect(p.category, PlaceCategory.other);
    expect(p.visitMinutes, 60);
    expect(p.address, '');
    expect(p.website, '');
    expect(p.visited, isFalse);
    expect(p.photos, isEmpty);
    expect(p.nameEn, '');
    expect(p.nameZh, '');
    expect(p.addressEn, '');
    expect(p.addressZh, '');
    expect(p.phone, '');
    final q = p.copyWith(nameEn: 'E', nameZh: 'Z', addressEn: 'AE', addressZh: 'AZ', phone: '1');
    expect([q.nameEn, q.nameZh, q.addressEn, q.addressZh, q.phone], ['E', 'Z', 'AE', 'AZ', '1']);
    expect(p.copyWith(visited: true, photos: ['x']).photos, ['x']);
    expect(p.copyWith(website: 'a.cn').website, 'a.cn');
    expect(p.copyWith(visitMinutes: 75).visitMinutes, 75);
  });

  test('Place yeni alanlar JSON gidiş-dönüş', () {
    final back = Place.fromJson(roundTrip(place.toJson()));
    expect(back.nameZh, '义乌国际商贸城');
    expect(back.addressZh, '义乌市福田路');
    expect(back.nameEn, 'Yiwu Market');
    expect(back.addressEn, 'Futian Rd, Yiwu');
    expect(back.phone, '+86 579 0000');
  });

  test('otel kategorisi adla okunur, diğerlerinden önce Başga sonda', () {
    expect(categoryFromName('hotel'), PlaceCategory.hotel);
    expect(PlaceCategory.values.last, PlaceCategory.other);
    expect(PlaceCategory.values.first, PlaceCategory.location); // seçicide ilk
  });

  test('Leg polyline JSON [[lat,lng]]', () {
    const leg = Leg(durationSec: 600, distanceM: 4100, polyline: [(1.0, 2.0), (3.0, 4.0)]);
    expect(leg.toJson()['polyline'], [
      [1.0, 2.0],
      [3.0, 4.0]
    ]);
    expect(Leg.fromJson(roundTrip(leg.toJson())).toJson(), leg.toJson());
  });

  test('PlanSettings ve RoutePlan JSON gidiş-dönüş', () {
    const s = PlanSettings(mode: TravelMode.walking, dailyHours: 6, dayStartMinute: 600);
    expect(PlanSettings.fromJson(roundTrip(s.toJson())).toJson(), s.toJson());
    expect(const PlanSettings().mode, TravelMode.driving);
    expect(const PlanSettings().dailyHours, isNull);
    expect(const PlanSettings().dayStartMinute, 540);

    final plan = RoutePlan(
      start: (29.0, 120.0),
      settings: s,
      createdAt: DateTime.utc(2026, 12, 9, 8),
      warnings: const [PlanWarning.noLocation],
      days: const [
        DayPlan(dayIndex: 0, stops: [
          PlannedStop(
            placeId: 'p1',
            reason: StopReason.nearestToYou,
            legFromPrev: Leg(durationSec: 720, distanceM: 4100, estimated: true),
            arriveMinute: 552,
            leaveMinute: 642,
          ),
        ]),
      ],
    );
    final back = RoutePlan.fromJson(roundTrip(plan.toJson()));
    expect(back.toJson(), plan.toJson());
    expect(back.days.single.stops.single.reason, StopReason.nearestToYou);
    expect(back.start, (29.0, 120.0));
  });

  test('RoutePlan start null olabilir; bilinmeyen uyarı atlanır', () {
    final j = RoutePlan(
      start: null,
      settings: const PlanSettings(),
      createdAt: DateTime.utc(2026),
      warnings: const [],
      days: const [],
    ).toJson();
    j['warnings'] = ['noLocation', 'eskiUyari'];
    final back = RoutePlan.fromJson(roundTrip(j));
    expect(back.start, isNull);
    expect(back.warnings, [PlanWarning.noLocation]);
  });

  test('Attachment json gidiş-dönüş', () {
    final a = Attachment(
      id: 'a1', placeId: 'p1', name: 'Price list.pdf', ext: 'pdf', size: 1234,
      addedAt: DateTime(2026, 12, 10, 9, 30), path: '/files/a1.pdf');
    final back = Attachment.fromJson(roundTrip(a.toJson()));
    expect(back.id, 'a1');
    expect(back.placeId, 'p1');
    expect(back.name, 'Price list.pdf');
    expect(back.ext, 'pdf');
    expect(back.size, 1234);
    expect(back.addedAt, DateTime(2026, 12, 10, 9, 30));
    expect(back.path, '/files/a1.pdf');
    expect(back.kind, DocKind.pdf);
  });

  test('docKindOf uzantıdan tür bulur', () {
    expect(docKindOf('PDF'), DocKind.pdf);
    expect(docKindOf('docx'), DocKind.word);
    expect(docKindOf('xlsx'), DocKind.excel);
    expect(docKindOf('pptx'), DocKind.powerpoint);
    expect(docKindOf('zip'), isNull);
  });
}
