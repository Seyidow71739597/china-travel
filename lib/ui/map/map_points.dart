import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../models/leg.dart';
import '../../models/map_layer.dart';
import '../../services/geo.dart';

/// Uygulama içi GCJ-02 noktanın haritada çizileceği yer.
/// Google'ın Çin yol haritası GCJ-02, uydu görüntüsü WGS-84'tür.
LatLng displayPoint(LatLng gcj, MapLayer layer) => layer == MapLayer.normal ? gcj : wgsOf(gcj);

/// Haritada dokunulan noktanın GCJ-02 karşılığı.
LatLng storedPoint(LatLng shown, MapLayer layer) => layer == MapLayer.normal ? shown : gcjOf(shown);

/// GCJ-02 → WGS-84 (uydu görüntüsü ve OpenStreetMap için).
LatLng wgsOf(LatLng gcj) {
  final w = CoordTransform.gcj02ToWgs84(gcj.$1, gcj.$2);
  return (w.lat, w.lng);
}

/// WGS-84 → GCJ-02.
LatLng gcjOf(LatLng wgs) {
  final g = CoordTransform.wgs84ToGcj02(wgs.$1, wgs.$2);
  return (g.lat, g.lng);
}

/// Haritadaki bir işaret. [label] varsa (sıra numarası) yazılır, yoksa [icon] çizilir.
class MapPin {
  final String id;
  final LatLng point;
  final String? label;
  final IconData icon;

  /// Yerin site ikonu; varsa ve [label] yoksa ikon yerine çizilir.
  final Uint8List? image;
  final bool isStart;

  /// Rotanın son durağı: yeşil çizilir.
  final bool isEnd;

  /// Gidilmiş yer: gri çizilir.
  final bool done;

  /// Kategori filtresine uymayan yer: soluk çizilir (kaybolmaz).
  final bool dimmed;
  const MapPin(
      {required this.id,
      required this.point,
      required this.icon,
      this.image,
      this.label,
      this.isStart = false,
      this.isEnd = false,
      this.done = false,
      this.dimmed = false});
}

/// Rota sonu rengi.
const kEndColor = Color(0xFF16A34A);

/// Haritadaki bir yol çizgisi; [estimated] ise kesikli çizilir (kuş uçuşu tahmin).
class MapLine {
  final List<LatLng> points;
  final bool estimated;
  const MapLine(this.points, {this.estimated = false});
}

/// Çin'in kaba sınırları (WGS-84 ≈ GCJ-02 bu ölçekte): güney, batı, kuzey, doğu.
const kChinaSouthWest = (18.0, 73.5);
const kChinaNorthEast = (53.6, 135.1);
const kChinaCenter = (35.0, 104.0);

/// Haritanın en fazla uzaklaşabileceği seviye (dar telefonda da Çin ekrana sığar).
const kMinZoom = 3.0;

/// Haritanın üstünde yüzen çubuk + filtre satırının kapladığı yükseklik (sığdırmada boş bırakılır).
const kMapTopInset = 150.0;

/// Filtre dışı işaretin saydamlığı.
const kDimmedPinAlpha = 0.35;

/// Telefonun konumu (mavi nokta).
const kMyLocationColor = Color(0xFF2563EB);
