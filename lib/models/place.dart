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

  /// Taksiye göstermek için isteğe bağlı İngilizce / Çince ad ve adres.
  final String nameEn;
  final String nameZh;
  final String addressEn;
  final String addressZh;
  final String phone;

  /// Sitenin ikonu (uygulama klasöründe) ve hangi site için indirildiği; ikon yoksa boş.
  final String iconPath;
  final String iconSite;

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
    this.nameEn = '',
    this.nameZh = '',
    this.addressEn = '',
    this.addressZh = '',
    this.phone = '',
    this.iconPath = '',
    this.iconSite = '',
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
    String? nameEn,
    String? nameZh,
    String? addressEn,
    String? addressZh,
    String? phone,
    String? iconPath,
    String? iconSite,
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
        nameEn: nameEn ?? this.nameEn,
        nameZh: nameZh ?? this.nameZh,
        addressEn: addressEn ?? this.addressEn,
        addressZh: addressZh ?? this.addressZh,
        phone: phone ?? this.phone,
        iconPath: iconPath ?? this.iconPath,
        iconSite: iconSite ?? this.iconSite,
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
        'nameEn': nameEn,
        'nameZh': nameZh,
        'addressEn': addressEn,
        'addressZh': addressZh,
        'phone': phone,
        'iconPath': iconPath,
        'iconSite': iconSite,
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
        nameEn: (j['nameEn'] as String?) ?? '',
        nameZh: (j['nameZh'] as String?) ?? '',
        addressEn: (j['addressEn'] as String?) ?? '',
        addressZh: (j['addressZh'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        iconPath: (j['iconPath'] as String?) ?? '',
        iconSite: (j['iconSite'] as String?) ?? '',
      );
}
