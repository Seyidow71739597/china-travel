import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/attachment.dart';

/// Belge türü adı (marka adları; iki dilde aynı).
String docKindLabel(DocKind k) => switch (k) {
      DocKind.pdf => 'PDF',
      DocKind.word => 'Word',
      DocKind.excel => 'Excel',
      DocKind.powerpoint => 'PowerPoint',
    };

Color docKindColor(DocKind k) => switch (k) {
      DocKind.pdf => const Color(0xFFDC2626),
      DocKind.word => const Color(0xFF2563EB),
      DocKind.excel => const Color(0xFF16A34A),
      DocKind.powerpoint => const Color(0xFFEA580C),
    };

IconData docKindIcon(DocKind k) => switch (k) {
      DocKind.pdf => LucideIcons.fileText,
      DocKind.word => LucideIcons.fileType,
      DocKind.excel => LucideIcons.fileSpreadsheet,
      DocKind.powerpoint => LucideIcons.presentation,
    };

/// Pastel zeminli belge türü kutucuğu (CategoryTile ile aynı biçim).
class DocBadge extends StatelessWidget {
  const DocBadge({super.key, required this.kind, this.size = 40});

  final DocKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = docKindColor(kind);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(docKindIcon(kind), size: size * 0.5, color: color),
    );
  }
}
