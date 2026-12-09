import 'category.dart';

/// Gidilecek bir yer. Koordinatlar her zaman GCJ-02.
class Place {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;
  final PlaceCategory category;

  /// Bu yerde geçirilecek tahmini süre (dakika).
  final int visitMinutes;
  final String note;

  /// Yerin sitesi (kullanıcının yazdığı gibi; açarken https eklenir).
  final String website;

  /// Bu yere gidildi mi (çizelgede üstü çizili, yeniden hesapta atlanır).
  final bool visited;

  /// Uygulama klasörüne kopyalanmış fotoğrafların yolları.
  final List<String> photos;

  const Place({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.address = '',
    this.category = PlaceCategory.other,
    this.visitMinutes = 60,
    this.note = '',
    this.website = '',
    this.visited = false,
    this.photos = const [],
  });

  Place copyWith({
    String? name,
    String? address,
    double? lat,
    double? lng,
    PlaceCategory? category,
    int? visitMinutes,
    String? note,
    String? website,
    bool? visited,
    List<String>? photos,
  }) =>
      Place(
        id: id,
        name: name ?? this.name,
        address: address ?? this.address,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        category: category ?? this.category,
        visitMinutes: visitMinutes ?? this.visitMinutes,
        note: note ?? this.note,
        website: website ?? this.website,
        visited: visited ?? this.visited,
        photos: photos ?? this.photos,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'lat': lat,
        'lng': lng,
        'category': category.name,
        'visitMinutes': visitMinutes,
        'note': note,
        'website': website,
        'visited': visited,
        'photos': photos,
      };

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        id: j['id'] as String,
        name: j['name'] as String,
        address: (j['address'] as String?) ?? '',
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        category: categoryFromName(j['category']),
        visitMinutes: (j['visitMinutes'] as num?)?.toInt() ?? 60,
        note: (j['note'] as String?) ?? '',
        website: (j['website'] as String?) ?? '',
        visited: (j['visited'] as bool?) ?? false,
        photos: [for (final x in (j['photos'] as List?) ?? const []) x as String],
      );
}
