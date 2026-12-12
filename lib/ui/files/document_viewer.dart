import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:office_viewer/office_viewer.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/library.dart';
import '../../services/file_service.dart';
import '../../state/app_controller.dart';

/// Belgeyi açar: açılış kaydı tutulur, PDF/PPTX kaldığı sayfadan başlar ve çıkarken sayfa saklanır.
Future<void> openDocument(BuildContext context, LibraryDoc d) async {
  final lib = context.read<AppController>().library;
  final current = lib.byId(d.id) ?? d;
  await lib.markOpened(d.id);
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DocumentViewerScreen(doc: current, onClose: (p) => lib.savePosition(d.id, p))));
}

/// Kaldığı yerden devam eden türler (sayfa / slayt).
bool resumesPosition(LibraryDoc d) => d.kind == DocKind.pdf || d.kind == DocKind.powerpoint;

/// Silmeden önce sorar; «Poz» seçilirse true.
Future<bool> confirmDeleteFile(BuildContext context, String name) async {
  final l = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(l.deleteFileConfirm(name)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        TextButton(
          key: const Key('confirm-delete-file'),
          onPressed: () => Navigator.pop(c, true),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
          child: Text(l.delete),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Belgeyi internetsiz, uygulama içinde gösterir (yalnızca okuma).
class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({super.key, required this.doc, this.registry, this.onClose});

  final LibraryDoc doc;

  /// Çıkarken son sayfa/slayt (yalnız PDF ve PowerPoint).
  final ValueChanged<int>? onClose;

  /// Testler için sahte motor.
  final OfficeEngineRegistry? registry;

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  late final controller = OfficeDocumentController(registry: widget.registry);
  bool searching = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = widget.doc;
    final start = resumesPosition(d) ? d.lastPosition : null;
    if (kIsWeb) {
      final bytes = await webBytes(d.path) ?? Uint8List(0);
      await controller.load(DocumentSource.bytes(bytes, fileName: d.originalFileName), initialPart: start);
    } else {
      await controller.load(DocumentSource.file(d.path, fileName: d.originalFileName), initialPart: start);
    }
  }

  @override
  void dispose() {
    if (resumesPosition(widget.doc) && controller.parts.isNotEmpty) {
      widget.onClose?.call(controller.currentPart);
    }
    controller.dispose();
    super.dispose();
  }

  OfficeViewerStrings _strings(AppLocalizations l) => OfficeViewerStrings(
        loading: l.loading,
        tryAgain: l.retry,
        passwordTitle: l.filePassword,
        passwordLabel: l.password,
        passwordWrong: l.wrongPassword,
        open: l.open,
        cancel: l.cancel,
        search: l.search,
        searchNoResults: l.notFound,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final strings = _strings(l);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.doc.title, overflow: TextOverflow.ellipsis),
        actions: [
          ValueListenableBuilder<List<PartInfo>>(
            valueListenable: controller.partsListenable,
            builder: (context, parts, _) => parts.length < 2
                ? const SizedBox.shrink()
                : ValueListenableBuilder<int>(
                    valueListenable: controller.currentPartListenable,
                    builder: (context, i, _) => Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(onPressed: controller.previousPart, icon: const Icon(LucideIcons.chevronLeft)),
                      Text('${i + 1} / ${parts.length}', key: const Key('part-indicator')),
                      IconButton(onPressed: controller.nextPart, icon: const Icon(LucideIcons.chevronRight)),
                    ]),
                  ),
          ),
          IconButton(
            key: const Key('doc-search'),
            onPressed: () => setState(() => searching = !searching),
            icon: Icon(searching ? LucideIcons.x : LucideIcons.search),
          ),
        ],
      ),
      body: Column(children: [
        if (searching)
          OfficeSearchBar(
            controller: controller,
            strings: strings,
            onClose: () => setState(() => searching = false),
          ),
        Expanded(
          child: OfficeDocumentView(
            controller: controller,
            strings: strings,
            errorBuilder: (context, error, retry) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(LucideIcons.fileX, size: 40, color: Color(0xFF9CA3AF)),
                  const SizedBox(height: 12),
                  Text(l.fileOpenError, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: retry, child: Text(l.retry)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
