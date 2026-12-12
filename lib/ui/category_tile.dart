import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/category.dart';
import 'labels.dart';

/// Pastel zeminli yuvarlak köşeli kutucuk, içinde kategori renginde Lucide ikonu;
/// yerin site ikonu ([image]) varsa onun yerine beyaz zeminde o resim.
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, this.size = 44, this.muted = false, this.image});

  final PlaceCategory category;
  final double size;
  final Uint8List? image;

  /// Gidilmiş yer: gri ve soluk.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted ? const Color(0xFF9CA3AF) : categoryColor(category);
    final img = image;
    if (img != null) {
      return Opacity(
        opacity: muted ? 0.5 : 1,
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size * 0.16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(size * 0.3),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Image.memory(img,
              key: const ValueKey('tile-img'),
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => Icon(categoryIcon(category), size: size * 0.5, color: color)),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(categoryIcon(category), size: size * 0.5, color: color),
    );
  }
}
