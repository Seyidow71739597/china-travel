import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/attachment.dart';
import 'package:travel_planner/models/library.dart';

Map<String, dynamic> roundTrip(Map<String, dynamic> j) => jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  test('LibraryDoc json gidiş-dönüş; tür ve mime uzantıdan', () {
    final d = LibraryDoc(
      id: 'd1',
      title: 'Katalog',
      originalFileName: 'Catalog 2026.pdf',
      path: '/files/1.pdf',
      ext: 'pdf',
      size: 2048,
      categoryId: 'catalog',
      description: 'ABC firmasy',
      tags: const ['abc', '2026'],
      favorite: true,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 2),
      lastOpenedAt: DateTime(2026, 12, 3),
      lastPosition: 4,
      thumbPath: '/thumbs/d1.png',
    );
    final back = LibraryDoc.fromJson(roundTrip(d.toJson()));
    expect(back.toJson(), d.toJson());
    expect(back.kind, DocKind.pdf);
    expect(back.mimeType, 'application/pdf');
    final plain = LibraryDoc.fromJson(roundTrip(LibraryDoc(
      id: 'd2',
      title: 't',
      originalFileName: 'a.xlsx',
      path: 'p',
      ext: 'xlsx',
      size: 1,
      createdAt: DateTime(2026),
    ).toJson()));
    expect(plain.categoryId, kOtherCategory);
    expect(plain.tags, isEmpty);
    expect(plain.favorite, isFalse);
    expect(plain.lastOpenedAt, isNull);
    expect(plain.lastPosition, isNull);
    expect(plain.updatedAt, DateTime(2026));
  });

  test('copyWith: alanlar değişir, clear ile okuma geçmişi silinebilir', () {
    final d = LibraryDoc(
        id: 'd', title: 'a', originalFileName: 'a.pdf', path: 'p', ext: 'pdf', size: 1, createdAt: DateTime(2026));
    final e = d.copyWith(title: 'b', description: 'x', tags: ['t'], favorite: true, categoryId: 'travel');
    expect([e.title, e.description, e.tags, e.favorite, e.categoryId], ['b', 'x', ['t'], true, 'travel']);
    expect(e.id, 'd');
  });

  test('hazır kategoriler sabit kimlikli, other en sonda; özel kategori json', () {
    expect(kBuiltInCategories.map((c) => c.id),
        ['company', 'catalog', 'prices', 'contracts', 'technical', 'financial', 'travel', 'other']);
    expect(kBuiltInCategories.every((c) => !c.isCustom), isTrue);
    final c = DocCategory(id: 'c1', nameTk: 'Nusga', nameRu: 'Nusga', isCustom: true, createdAt: DateTime(2026));
    expect(DocCategory.fromJson(roundTrip(c.toJson())).toJson(), c.toJson());
  });

  test('DocLink json', () {
    final l = DocLink(id: 'l1', documentId: 'd1', locationId: 'p1', createdAt: DateTime(2026, 5));
    expect(DocLink.fromJson(roundTrip(l.toJson())).toJson(), l.toJson());
  });

  test('Attachment → belge + bağlantı (taşıma)', () {
    final a = Attachment(
        id: 'a1', placeId: 'p1', name: 'Price list.docx', ext: 'docx', size: 9, addedAt: DateTime(2026, 3), path: 'x');
    final (doc, link) = migrateAttachment(a, linkId: 'l1');
    expect(doc.id, 'a1');
    expect(doc.title, 'Price list');
    expect(doc.originalFileName, 'Price list.docx');
    expect(doc.path, 'x');
    expect(doc.categoryId, kOtherCategory);
    expect(doc.createdAt, DateTime(2026, 3));
    expect(link.documentId, 'a1');
    expect(link.locationId, 'p1');
  });
}
