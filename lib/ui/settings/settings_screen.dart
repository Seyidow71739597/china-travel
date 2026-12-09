import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../services/update_service.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

/// Dil, güncelleme, deneme yerleri ve hepsini silme.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(l.language, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: kGrey)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'tk', label: Text('Türkmençe')),
            ButtonSegment(value: 'ru', label: Text('Русский')),
          ],
          selected: {c.localeCode},
          onSelectionChanged: (v) => c.setLocale(v.first),
        ),
        const SizedBox(height: 24),
        const _UpdateCard(),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: () async {
            await c.addSamplePlaces();
            if (context.mounted) Navigator.pop(context);
          },
          icon: const Icon(LucideIcons.flaskConical),
          label: Text(l.addSamplePlaces),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB91C1C)),
          onPressed: c.places.isEmpty
              ? null
              : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      content: Text(l.deleteAllConfirm),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
                        TextButton(
                          key: const ValueKey('confirm-delete-all'),
                          style: TextButton.styleFrom(foregroundColor: const Color(0xFFB91C1C)),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(l.delete),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) await c.clearPlaces();
                },
          icon: const Icon(LucideIcons.trash2),
          label: Text(l.deleteAll),
        ),
      ]),
    );
  }
}

/// Sürüm + «Täzelenmäni barla»; yeni sürüm varsa notlar ve «Ýükle» (isteğe bağlı).
class _UpdateCard extends StatelessWidget {
  const _UpdateCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final text = Theme.of(context).textTheme;
    final u = c.update;
    final info = u?.status == UpdateStatus.available ? u!.info : null;
    final progress = c.downloadProgress;
    final downloading = progress != null && progress < 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(LucideIcons.refreshCw, color: kGrey),
            const SizedBox(width: 10),
            Expanded(
              child: Text(c.appVersion.isEmpty ? '' : l.currentVersion(c.appVersion), style: text.bodyMedium),
            ),
          ]),
          const SizedBox(height: 10),
          OutlinedButton(
            key: const ValueKey('check-update'),
            onPressed: c.checkingUpdate || downloading ? null : c.checkUpdate,
            child: c.checkingUpdate
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l.checkUpdate),
          ),
          if (u?.status == UpdateStatus.upToDate) ...[
            const SizedBox(height: 8),
            Text(l.upToDate, style: text.bodyMedium?.copyWith(color: const Color(0xFF16A34A))),
          ],
          if (u?.status == UpdateStatus.error) ...[
            const SizedBox(height: 8),
            Text(l.updateError, style: const TextStyle(color: Color(0xFFB91C1C))),
          ],
          if (info != null) ...[
            const Divider(height: 24),
            Text(l.updateAvailable(info.version), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(notesFor(info.notes, c.localeCode), style: text.bodyMedium?.copyWith(color: kGrey)),
            const SizedBox(height: 12),
            if (downloading) ...[
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 6),
              Text(l.downloading((progress * 100).round()), style: text.bodySmall?.copyWith(color: kGrey)),
            ] else
              FilledButton.icon(
                key: const ValueKey('download-update'),
                onPressed: c.installUpdate,
                icon: const Icon(LucideIcons.download),
                label: Text(l.downloadUpdate),
              ),
            if (c.downloadFailed) ...[
              const SizedBox(height: 8),
              Text(l.downloadError, style: const TextStyle(color: Color(0xFFB91C1C))),
            ],
          ],
        ]),
      ),
    );
  }
}
