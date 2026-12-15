import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import 'theme.dart';

const _red = Color(0xFFDC2626);

/// Aýyrmak / pozmak tassyklamasy: arkasy bulanyk, ortada [name] (bar bolsa) we sorag, «Ýok / Hawa».
/// Anahtarlar: `rm-no`, [yesKey] (Hawa; adaty `qa-confirm-delete`). «Hawa» basylsa true.
Future<bool> confirmRemove(BuildContext context,
    {String name = '', String? message, Key yesKey = const ValueKey('qa-confirm-delete')}) async {
  final l = AppLocalizations.of(context)!;
  final ok = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: l.cancel,
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (ctx, _, __) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: Dialog(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Center(
              child: CircleAvatar(
                radius: 24,
                backgroundColor: Color(0xFFFEE2E2),
                child: Icon(LucideIcons.trash2, color: _red),
              ),
            ),
            const SizedBox(height: 14),
            if (name.isNotEmpty) ...[
              Text(name,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
            ],
            Text(message ?? l.removeConfirmQ, textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
            const SizedBox(height: 20),
            Row(spacing: 12, children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('rm-no'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.answerNo),
                ),
              ),
              Expanded(
                child: FilledButton(
                  key: yesKey,
                  style: FilledButton.styleFrom(backgroundColor: _red, minimumSize: const Size.fromHeight(44)),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.answerYes),
                ),
              ),
            ]),
          ]),
        ),
      ),
    ),
    transitionBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
  );
  return ok == true;
}

/// Sanaw setiriniň «…» düwmesi: menýuda ýeke «✕ Aýyr»; basylsa [confirmRemove] soraýar.
/// [key] düwmäniň, [itemKey] menýu elementiniň açary.
class RemoveMenu extends StatelessWidget {
  const RemoveMenu({super.key, required this.itemKey, required this.name, required this.onRemove, this.message});

  final Key itemKey;
  final String name;
  final String? message;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return PopupMenuButton<String>(
      icon: const Icon(LucideIcons.ellipsis, color: kGrey),
      onSelected: (_) async {
        if (await confirmRemove(context, name: name, message: message)) onRemove();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          key: itemKey,
          value: 'del',
          child: Row(spacing: 8, children: [
            const Icon(LucideIcons.x, color: _red, size: 18),
            Text(l.removeAction, style: const TextStyle(color: _red)),
          ]),
        ),
      ],
    );
  }
}
