/// Yer kategorisi. Sıra arayüzdeki listeyle aynı; «Ýer» (konum) yeni yerlerde varsayılan.
enum PlaceCategory { location, factory, bazaar, market, restaurant, office, hotel, other }

PlaceCategory categoryFromName(Object? name) => PlaceCategory.values
    .firstWhere((c) => c.name == name, orElse: () => PlaceCategory.other);
