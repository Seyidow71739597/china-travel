import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/category.dart';
import '../category_tile.dart';
import '../theme.dart';

/// Görseldeki liste satırı: yuvarlak ikon (+ sıra numarası), ad, gri alt metin.
class StopRow extends StatelessWidget {
  const StopRow({
    super.key,
    required this.category,
    this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.number,
    this.time,
    this.goLabel,
    this.onGo,
    this.visited = false,
  });

  final bool visited;

  final PlaceCategory category;
  final Uint8List? image;
  final String title;
  final String subtitle;
  final int? number;
  final String? time;
  final String? goLabel;
  final VoidCallback onTap;
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          SizedBox(
            width: 48,
            height: 48,
            child: Stack(clipBehavior: Clip.none, children: [
              CategoryTile(category: category, muted: visited, image: image),
              if (number != null)
                Positioned(
                  right: 0,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(minWidth: 20),
                    decoration: BoxDecoration(
                      color: kNavy,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text('$number',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                      color: visited ? kGrey : kText,
                      fontWeight: FontWeight.w500,
                      decoration: visited ? TextDecoration.lineThrough : null)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: kGrey)),
            ]),
          ),
          if (time == null && onGo == null)
            visited
                ? const Icon(LucideIcons.circleCheck, color: Color(0xFF16A34A))
                : const Icon(LucideIcons.chevronRight, color: kGrey, size: 20),
          if (time != null || onGo != null)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (time != null) Text(time!, style: text.labelMedium?.copyWith(color: kGrey)),
              if (onGo != null)
                TextButton(
                  onPressed: onGo,
                  style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  child: Text(goLabel ?? ''),
                ),
            ]),
        ]),
      ),
    );
  }
}
