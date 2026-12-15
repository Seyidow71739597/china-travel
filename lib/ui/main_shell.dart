import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/update_service.dart';
import '../state/app_controller.dart';
import 'home/home_screen.dart';
import 'library/library_screen.dart';
import 'proc/proc_screen.dart';
import 'qa/qa_screen.dart';
import 'settings/settings_screen.dart';

/// Ana bölümler: Karta, Kitaphana, Soraglar ve Satyn alyş (alttaki sekmeler). Hepsi canlı kalır.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.promptSetup = false});

  final bool promptSetup;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  /// Uygulamaya dönünce bağlantı yeniden denetlenir (ör. VPN sonradan açıldıysa uyarı kalkar).
  late final _lifecycle = AppLifecycleListener(onResume: () => context.read<AppController>().checkOnline());

  late final AppController _c = context.read<AppController>();
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _c.addListener(_maybePrompt);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_maybePrompt()));
  }

  @override
  void dispose() {
    _c.removeListener(_maybePrompt);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Güncellemeden sonra «näme üýtgedi», yoksa açılışta bulunan yeni sürüm: bir kez, sırayla.
  Future<void> _maybePrompt() async {
    if (_dialogOpen || !mounted) return;
    final news = _c.whatsNew, up = _c.updatePrompt;
    if (news == null && up == null) return;
    _dialogOpen = true;
    final l = AppLocalizations.of(context)!;
    if (news != null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => _NotesDialog(
          key: const ValueKey('whats-new'),
          title: l.whatsNewTitle(news.version),
          notes: notesFor(news.notes, _c.localeCode),
          actions: [
            FilledButton(
                key: const ValueKey('whats-new-ok'), onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
          ],
        ),
      );
      await _c.dismissWhatsNew();
    } else if (up != null) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => _NotesDialog(
          key: const ValueKey('update-dialog'),
          title: l.updateAvailable(up.version),
          notes: notesFor(up.notes, _c.localeCode),
          actions: [
            TextButton(
                key: const ValueKey('update-later'), onPressed: () => Navigator.pop(ctx, false), child: Text(l.later)),
            FilledButton(
                key: const ValueKey('update-now'), onPressed: () => Navigator.pop(ctx, true), child: Text(l.updateNow)),
          ],
        ),
      );
      if (go == true && mounted) {
        // ilerleme Sazlamalar'daki güncelleme kartında görünür
        unawaited(_c.installUpdate());
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      } else {
        await _c.dismissUpdatePrompt();
      }
    }
    _dialogOpen = false;
    unawaited(_maybePrompt()); // ikisi de varsa sıradaki
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      // sekmeler bir sahypada açyk durýar: her biriniň sanawy öz aýlaw dolandyryjysyny ulanýar
      // (umumy dolandyryjy birnäçe sanawa birikse aýlanma zolagy işlemeýär)
      body: IndexedStack(index: index, children: [
        for (final tab in [
          HomeScreen(promptSetup: widget.promptSetup),
          const LibraryScreen(),
          const QaScreen(),
          const ProcScreen(),
        ])
          PrimaryScrollController.none(child: tab),
      ]),
      bottomNavigationBar: NavigationBar(
        height: 64,
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: [
          NavigationDestination(key: const ValueKey('tab-map'), icon: const Icon(LucideIcons.map), label: l.mapTab),
          NavigationDestination(
              key: const ValueKey('tab-library'), icon: const Icon(LucideIcons.libraryBig), label: l.library),
          NavigationDestination(
              key: const ValueKey('tab-qa'), icon: const Icon(LucideIcons.clipboardList), label: l.qaTab),
          NavigationDestination(
              key: const ValueKey('tab-proc'), icon: const Icon(LucideIcons.shoppingCart), label: l.procTab),
        ],
      ),
    );
  }
}

/// Sürüm notu penceresi: başlık, seçili dildeki maddeler (uzunsa kayar), butonlar.
class _NotesDialog extends StatelessWidget {
  const _NotesDialog({super.key, required this.title, required this.notes, required this.actions});
  final String title;
  final String notes;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(notes)),
        actions: actions,
      );
}
