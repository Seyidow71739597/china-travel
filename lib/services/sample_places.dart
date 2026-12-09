import '../models/category.dart';

/// Deneme için Çin'in farklı şehirlerinde yerler (GCJ-02, yaklaşık).
/// (ad, enlem, boylam, kategori)
const kSamplePlaces = <(String, double, double, PlaceCategory)>[
  ('Yiwu bazary', 29.3335, 120.1050, PlaceCategory.bazaar),
  ('Hangzhou fabrigi', 30.2741, 120.1551, PlaceCategory.factory),
  ('Shanghai ofisi', 31.2304, 121.4737, PlaceCategory.office),
  ('Suzhou fabrigi', 31.3150, 120.6690, PlaceCategory.factory),
  ('Ningbo marketi', 29.8683, 121.5440, PlaceCategory.market),
  ('Nanjing restorany', 32.0415, 118.7842, PlaceCategory.restaurant),
];
