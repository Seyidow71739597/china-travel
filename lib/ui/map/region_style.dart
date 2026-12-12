import 'package:flutter/material.dart';

import '../../models/leg.dart';
import '../theme.dart';

/// Çin dışını soluklaştıran nötr örtü; Çin'in içi çok hafif mavi.
const kOutsideMask = Color(0x8CE9ECF0);
const kChinaTint = Color(0x0D2563EB);

/// Dış sınır: lacivert, ~3 dp, altında açık hale. Ülke görünümünde kesikli, yakında düz.
const kOutlineColor = Color(0xFF1E3A8A);
const kOutlineWidth = 3.0;
const kOutlineHalo = Color(0xB3FFFFFF);
const kOutlineHaloWidth = 7.0;

/// Eyalet sınırları: ince, düz, soluk mavi-gri.
const kProvinceColor = Color(0xFF8DA0B8);
const kProvinceWidth = 1.0;

/// Eyalet adı (İngilizce).
const kRegionLabelStyle = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.4,
  color: Color(0xFF4B5D78),
  shadows: [Shadow(color: Colors.white, blurRadius: 3), Shadow(color: Colors.white, blurRadius: 6)],
);

/// Şehir adı (İngilizce), solunda küçük nokta.
const kCityLabelStyle = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w500,
  color: Color(0xFF1F2937),
  shadows: [Shadow(color: Colors.white, blurRadius: 3), Shadow(color: Colors.white, blurRadius: 6)],
);
const kCityDot = Color(0xFF1E3A8A);

/// Seçilen eyalet: bu kadar büyür, açık mavi dolgu ve mavi kenar; geri kalan beyazla soluklaşır.
const kSelectedScale = 1.06;
const kSelectedFill = Color(0x2E2563EB);
const kSelectedBorder = kBlue;
const kSelectedDim = Color(0x8CFFFFFF);
const kSelectAnimation = Duration(milliseconds: 220);

/// Örtünün dış çerçevesi: bütün dünya (delikleri Çin).
const List<LatLng> kWorldRing = [(-85, -179.9), (85, -179.9), (85, 0), (85, 179.9), (-85, 179.9), (-85, 0)];
