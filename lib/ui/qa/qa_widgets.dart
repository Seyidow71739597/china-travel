import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/app_localizations.dart';
import '../files/file_format.dart';
import '../theme.dart';

/// Silme onayı (kırmızı «Poz»); onaylanırsa true.
Future<bool> confirmQaDelete(BuildContext context, String message) async {
  final l = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
        TextButton(
          key: const ValueKey('qa-confirm-delete'),
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
          child: Text(l.delete),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Küçük yuvarlak rozet (tür, grup, öncelik, zorunlu).
class QaBadge extends StatelessWidget {
  const QaBadge({super.key, required this.label, this.color = kGrey, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}

/// Duşuşyk adı (hökmany däl) ve meýilleşdirilende senesi (başta ertir).
class VisitDialog extends StatefulWidget {
  const VisitDialog({super.key, required this.plan, this.title, this.initialTitle = '', this.initialDate});
  final bool plan;

  /// Düzenlemede pencere başlığı ve başlangıç değerleri.
  final String? title;
  final String initialTitle;
  final DateTime? initialDate;

  @override
  State<VisitDialog> createState() => _VisitDialogState();
}

class _VisitDialogState extends State<VisitDialog> {
  late final _title = TextEditingController(text: widget.initialTitle);
  late DateTime date =
      widget.initialDate ?? (widget.plan ? DateTime.now().add(const Duration(days: 1)) : DateTime.now());

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title ?? (widget.plan ? l.lqPlan : l.lqStart)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          key: const ValueKey('visit-title'),
          controller: _title,
          decoration: InputDecoration(labelText: l.visitTitleLabel),
        ),
        if (widget.plan)
          ListTile(
            key: const ValueKey('visit-date'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendar, color: kBlue),
            title: Text(l.visitDateLabel),
            trailing: Text(formatDate(date)),
            onTap: () async {
              final now = DateTime.now();
              final d = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 3),
              );
              if (d != null) setState(() => date = d);
            },
          ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
          key: const ValueKey('visit-ok'),
          onPressed: () => Navigator.pop(context, (_title.text.trim(), date)),
          child: Text(widget.title != null ? l.save : (widget.plan ? l.lqPlan : l.lqStart)),
        ),
      ],
    );
  }
}
