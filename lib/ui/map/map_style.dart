import 'dart:convert';

/// Bu yakınlıktan itibaren Google'ın yol ve mekân yazıları görünür (Çince olabilir).
/// Daha uzakta Google yazısı hiç yok; adları uygulamanın İngilizce katmanı çizer.
const kRoadLabelZoom = 9.0;

const _land = '#f6f4ef';
const _water = '#cde3f1';

/// Google haritası stili (2026-12-11 kullanıcı kararı A).
/// İdari, su ve arazi yazıları ile sınır çizgileri her zaman gizli: sınırları ve adları biz çiziyoruz.
/// Uyduda renk kuralı yok: yol çizgileri fotoğrafı örtmesin.
String googleMapStyle({required double zoom, bool satellite = false}) {
  final rules = <Map<String, Object>>[
    if (zoom < kRoadLabelZoom) _rule(element: 'labels', visibility: 'off'),
    _rule(feature: 'administrative', element: 'labels', visibility: 'off'),
    _rule(feature: 'administrative', element: 'geometry', visibility: 'off'),
    _rule(feature: 'water', element: 'labels', visibility: 'off'),
    _rule(feature: 'landscape', element: 'labels', visibility: 'off'),
    if (!satellite) ..._colors,
  ];
  return jsonEncode(rules);
}

final _colors = [
  _rule(feature: 'landscape', element: 'geometry', color: _land),
  _rule(feature: 'water', element: 'geometry', color: _water),
  _rule(feature: 'poi', element: 'geometry', color: '#efece4'),
  _rule(feature: 'poi.park', element: 'geometry', color: '#e3eedb'),
  _rule(feature: 'road', element: 'geometry', color: '#ffffff'),
  _rule(feature: 'road.highway', element: 'geometry', color: '#f5e6c4'),
];

Map<String, Object> _rule({String? feature, required String element, String? visibility, String? color}) => {
      if (feature != null) 'featureType': feature,
      'elementType': element,
      'stylers': [
        if (visibility != null) {'visibility': visibility},
        if (color != null) {'color': color},
      ],
    };
