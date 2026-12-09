import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/category.dart';
import '../labels.dart';

/// Renkli kutucuk sırası; seçilen kutucuk kategori rengine boyanır ve genişleyip adını gösterir.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({super.key, required this.selected, required this.onChanged});

  final PlaceCategory selected;
  final ValueChanged<PlaceCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final cat in PlaceCategory.values) ...[
          _Tile(
            key: ValueKey('cat-${cat.name}'),
            category: cat,
            label: categoryLabel(l, cat),
            selected: cat == selected,
            onTap: () => onChanged(cat),
          ),
          const SizedBox(width: 8),
        ],
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.category, required this.label, required this.selected, required this.onTap});

  final PlaceCategory category;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: 46,
          padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 12),
          decoration: BoxDecoration(
            color: selected ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]
                : const [],
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(categoryIcon(category), size: 22, color: selected ? Colors.white : color),
              if (selected) ...[
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
