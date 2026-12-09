import 'package:flutter/material.dart';

import '../models/category.dart';
import 'labels.dart';

/// Pastel zeminli yuvarlak köşeli kutucuk, içinde kategori renginde Lucide ikonu.
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, this.size = 44, this.muted = false});

  final PlaceCategory category;
  final double size;

  /// Gidilmiş yer: gri ve soluk.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted ? const Color(0xFF9CA3AF) : categoryColor(category);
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
