import 'package:flutter/material.dart';

import '../../models/library.dart';
import '../theme.dart';
import 'doc_badge.dart';
import 'document_viewer.dart';

/// Belge satırı: tür kutucuğu, başlık, alt bilgi, sağda işlem. Dokununca görüntüleyici açılır.
class DocTile extends StatelessWidget {
  const DocTile({super.key, required this.doc, required this.subtitle, this.trailing});

  final LibraryDoc doc;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final d = doc;
    return InkWell(
      key: ValueKey('file-${d.id}'),
      borderRadius: BorderRadius.circular(kButtonRadius),
      onTap: () => openDocument(context, d),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          DocBadge(kind: d.kind),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyLarge),
              Text(subtitle,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: kGrey)),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      ),
    );
  }
}
