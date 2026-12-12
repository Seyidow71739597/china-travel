import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/library.dart';
import '../../services/update_service.dart';
import '../../state/app_controller.dart';
import '../files/doc_badge.dart';
import '../files/file_format.dart';
import '../setup/trip_setup_screen.dart';
import '../qa/qa_widgets.dart';
import '../theme.dart';
import 'transfer_screen.dart';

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
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            key: const ValueKey('trip-start'),
            leading: const Icon(LucideIcons.planeLanding, color: kBlue),
            title: Text(l.tripStart),
            subtitle: Text(c.trip.arrival == null ? l.notChosen : c.trip.arrivalName),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const TripSetupScreen())),
          ),
        ),
        if (c.transfer.supported) ...[
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              key: const ValueKey('settings-transfer'),
              leading: const Icon(LucideIcons.arrowRightLeft, color: kBlue),
              title: Text(l.trTitle),
              subtitle: Text(l.trCardHint),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TransferScreen())),
            ),
          ),
        ],
        const SizedBox(height: 24),
        const _StorageCard(),
        const SizedBox(height: 24),
        const _UpdateCard(),
        const SizedBox(height: 32),
        const _PresetButton(),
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

/// Kitaphana depolama bilgisi: sayı, eýelän ýeri, türlere göre, bulunamayan dosyalar.
class _StorageCard extends StatefulWidget {
  const _StorageCard();

  @override
  State<_StorageCard> createState() => _StorageCardState();
}

class _StorageCardState extends State<_StorageCard> {
  Future<List<String>>? _missing;
  int _checkedCount = -1;
  late Future<VideoStorage> _videos = context.read<AppController>().videoStorage();

  Future<void> _clean(int n) async {
    final l = AppLocalizations.of(context)!;
    final app = context.read<AppController>();
    if (!await confirmQaDelete(context, l.storageCleanConfirm(n))) return;
    final done = await app.cleanUnusedVideos();
    if (!mounted) return;
    final next = app.videoStorage();
    setState(() {
      _videos = next;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(done == null ? l.storageCleanRefused : l.storageCleaned(done))));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final lib = context.watch<AppController>().library;
    final st = lib.stats;
    if (_checkedCount != st.count) {
      _checkedCount = st.count;
      _missing = lib.missingFiles();
    }
    final text = Theme.of(context).textTheme;
    Widget row(String label, String value, {Widget? leading}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            if (leading != null) ...[leading, const SizedBox(width: 10)],
            Expanded(child: Text(label, style: text.bodyMedium)),
            Text(value, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ]),
        );
    return Card(
      key: const ValueKey('storage-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(LucideIcons.hardDrive, color: kBlue, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(l.storageTitle, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 8),
          row(l.storageCount, '${st.count}'),
          row(l.storageUsed, formatSize(st.bytes)),
          const Divider(height: 20),
          for (final k in DocKind.values)
            row(docKindLabel(k), '${st.byKind[k] ?? 0}', leading: DocBadge(kind: k, size: 24)),
          const Divider(height: 20),
          FutureBuilder<VideoStorage>(
            future: _videos,
            builder: (context, snap) {
              final v = snap.data;
              if (v == null) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                row(l.storageVideos, l.storageVideoUsed(v.count, formatSize(v.bytes)),
                    leading: const Icon(LucideIcons.film, color: kBlue, size: 22)),
                if (v.unusedCount > 0) ...[
                  Text(l.storageUnused(v.unusedCount, formatSize(v.unusedBytes)),
                      style: text.bodySmall?.copyWith(color: kGrey)),
                  TextButton.icon(
                    key: const ValueKey('storage-clean'),
                    onPressed: () => _clean(v.unusedCount),
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: Text(l.storageClean),
                  ),
                ],
              ]);
            },
          ),
          FutureBuilder<List<String>>(
            future: _missing,
            builder: (context, snap) {
              final n = snap.data?.length ?? 0;
              if (n == 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l.storageMissing(n),
                    key: const ValueKey('storage-missing'), style: const TextStyle(color: Color(0xFFB45309))),
              );
            },
          ),
        ]),
      ),
    );
  }
}

/// Hazır zawod saparı (`assets/preset/trip.json`, git dışı). Dosya yoksa hiçbir şey göstermez.
class _PresetButton extends StatefulWidget {
  const _PresetButton();

  @override
  State<_PresetButton> createState() => _PresetButtonState();
}

class _PresetButtonState extends State<_PresetButton> {
  AssetBundle? _bundle;
  Future<String?>? _source;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final b = DefaultAssetBundle.of(context);
    if (b == _bundle) return;
    _bundle = b;
    _source = b.loadString(kTripPresetAsset).then<String?>((s) => s, onError: (_) => null);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        future: _source,
        builder: (context, snap) {
          final src = snap.data;
          if (src == null) return const SizedBox.shrink();
          final l = AppLocalizations.of(context)!;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FilledButton.tonalIcon(
              key: const ValueKey('preset-add'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final n = await context.read<AppController>().addTripPreset(src);
                messenger.showSnackBar(SnackBar(content: Text(l.presetAdded(n))));
              },
              icon: const Icon(LucideIcons.factory),
              label: Text(l.presetAdd),
            ),
          );
        },
      );
}
