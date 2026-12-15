import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/app_localizations.dart';
import '../../services/transfer/transfer_core.dart' show TransferError;
import '../../state/app_controller.dart';
import '../../state/transfer_controller.dart';
import '../files/file_format.dart';
import '../labels.dart';
import '../theme.dart';

/// Telefonlar arası tam aktarım: gönder (QR göster) ya da al (QR oku → önizleme → onay).
class TransferScreen extends StatelessWidget {
  const TransferScreen({super.key});

  /// Değiştirme sürerken ekrandan çıkılmaz (yarıda kalırsa açılışta eski veri geri gelir).
  static const _busy = {TransferStep.importing, TransferStep.replacing, TransferStep.verifying};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final app = context.watch<AppController>();
    final tr = app.transfer;
    return PopScope(
      canPop: !_busy.contains(tr.step),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) tr.cancel();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.trTitle)),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          if (tr.role == TransferRole.none) ..._start(context, l, tr),
          if (tr.role == TransferRole.sender) ..._sender(context, l, tr),
          if (tr.role == TransferRole.receiver) ..._receiver(context, l, tr),
        ]),
      ),
    );
  }

  List<Widget> _start(BuildContext context, AppLocalizations l, TransferController tr) => [
        Card(
          color: const Color(0xFFEFF6FF),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(LucideIcons.arrowRightLeft, color: kBlue),
              const SizedBox(height: 8),
              Text(l.trOneWay),
              const SizedBox(height: 8),
              Text(l.trNetworkHint, style: const TextStyle(color: kGrey)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('tr-send'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: tr.startSend,
          icon: const Icon(LucideIcons.send),
          label: Text(l.trSend),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          key: const ValueKey('tr-receive'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () async {
            final code =
                await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const _ScanScreen()));
            if (code != null) await tr.receive(code);
          },
          icon: const Icon(LucideIcons.scanQrCode),
          label: Text(l.trReceive),
        ),
      ];

  Widget _cancel(AppLocalizations l, TransferController tr) => OutlinedButton(
        key: const ValueKey('tr-cancel'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: tr.cancel,
        child: Text(l.cancel),
      );

  Widget _progress(AppLocalizations l, TransferController tr) {
    final pct = tr.total == 0 ? 100 : (tr.done * 100 ~/ tr.total).clamp(0, 100);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LinearProgressIndicator(key: const ValueKey('tr-progress'), value: tr.total == 0 ? null : pct / 100),
      const SizedBox(height: 8),
      Text(l.trProgress(formatSize(tr.done), formatSize(tr.total), pct)),
      Text(l.trFilesN(tr.files), style: const TextStyle(color: kGrey)),
    ]);
  }

  Widget _status(String text, {IconData? icon, Color color = kBlue, bool spin = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          if (spin)
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
          else if (icon != null)
            Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: color))),
        ]),
      );

  List<Widget> _failure(AppLocalizations l, TransferController tr, {required bool receiver}) => [
        _status(l.trFailed, icon: LucideIcons.circleAlert, color: const Color(0xFFDC2626)),
        if (tr.error != null) Text(transferErrorText(l, tr.error!, tr.otherApp)),
        if (tr.error == TransferError.unreachable) ...[
          const SizedBox(height: 8),
          Text(l.trHintNetwork, key: const ValueKey('tr-hint')),
          if (tr.errorDetail?.isNotEmpty ?? false) ...[
            const SizedBox(height: 8),
            Text('${l.trTried}\n${tr.errorDetail}',
                key: const ValueKey('tr-detail'), style: const TextStyle(color: kGrey, fontSize: 12)),
          ],
        ],
        if (receiver) ...[const SizedBox(height: 8), Text(l.trDataSafe, style: const TextStyle(color: kGrey))],
        const SizedBox(height: 16),
        if (tr.canRetry) ...[
          FilledButton(
            key: const ValueKey('tr-retry'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: tr.retry,
            child: Text(l.trRetry),
          ),
          const SizedBox(height: 8),
        ],
        _cancel(l, tr),
      ];

  Widget _done(AppLocalizations l, TransferController tr) => FilledButton(
        key: const ValueKey('tr-done'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: tr.cancel,
        child: Text(l.trDone),
      );

  List<Widget> _sender(BuildContext context, AppLocalizations l, TransferController tr) => switch (tr.step) {
        TransferStep.preparing => [_status(l.trPreparing, spin: true)],
        TransferStep.waiting => [
            _status(l.trWaiting, spin: true),
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: QrImageView(data: tr.code ?? '', size: 260),
              ),
            ),
            const SizedBox(height: 12),
            Text(l.trShowQr, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('${l.trFilesN(tr.files)} · ${formatSize(tr.total)}',
                textAlign: TextAlign.center, style: const TextStyle(color: kGrey)),
            const SizedBox(height: 16),
            _cancel(l, tr),
          ],
        TransferStep.sending || TransferStep.verifying => [
            _status(tr.step == TransferStep.sending ? l.trSending : l.trVerifying, spin: true),
            _progress(l, tr),
            const SizedBox(height: 16),
            _cancel(l, tr),
          ],
        TransferStep.completed => [
            _status(l.trCompleted, icon: LucideIcons.circleCheck, color: const Color(0xFF059669)),
            Text(l.trCompletedSender),
            const SizedBox(height: 16),
            _done(l, tr),
          ],
        TransferStep.expired => [_status(l.trExpired, icon: LucideIcons.clock), _done(l, tr)],
        _ => _failure(l, tr, receiver: false),
      };

  List<Widget> _receiver(BuildContext context, AppLocalizations l, TransferController tr) => switch (tr.step) {
        TransferStep.connecting => [_status(l.trConnecting, spin: true)],
        TransferStep.confirm => _confirm(context, l, tr),
        TransferStep.receiving => [
            _status(l.trReceiving, spin: true),
            _progress(l, tr),
            const SizedBox(height: 16),
            _cancel(l, tr)
          ],
        TransferStep.importing => [_status(l.trImporting, spin: true), _progress(l, tr)],
        TransferStep.replacing => [_status(l.trReplacing, spin: true), _progress(l, tr)],
        TransferStep.verifying => [_status(l.trVerifying, spin: true), _progress(l, tr)],
        TransferStep.completed => [
            _status(l.trCompleted, icon: LucideIcons.circleCheck, color: const Color(0xFF059669)),
            Text(l.trCompletedReceiver),
            const SizedBox(height: 8),
            Text(l.trOneWay, style: const TextStyle(color: kGrey)),
            const SizedBox(height: 16),
            _done(l, tr),
          ],
        _ => _failure(l, tr, receiver: true),
      };

  List<Widget> _confirm(BuildContext context, AppLocalizations l, TransferController tr) {
    final now = tr.current, next = tr.incoming!;
    final rows = <(String, String, int?, int)>[
      ('places', l.trPlaces, now?.places, next.places),
      ('documents', l.qtDocs, now?.documents, next.documents),
      ('questions', l.trQuestions, now?.questions, next.questions),
      ('visits', l.trVisits, now?.visits, next.visits),
      ('projects', l.trProjects, now?.projects, next.projects),
      ('suppliers', l.suppliers, now?.suppliers, next.suppliers),
      ('photos', l.trPhotos, now?.photos, next.photos),
      ('videos', l.trVideos, now?.videos, next.videos),
      ('files', l.trFiles, now?.files, next.files),
    ];
    const head = TextStyle(fontWeight: FontWeight.w600, color: kGrey);
    return [
      Text(l.trConfirmTitle, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Card(
        color: const Color(0xFFFEF2F2),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(LucideIcons.triangleAlert, color: Color(0xFFDC2626)),
            const SizedBox(width: 10),
            Expanded(child: Text(l.trConfirmWarn)),
          ]),
        ),
      ),
      if (tr.otherApp != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(l.trSenderVersion(tr.otherApp!), style: const TextStyle(color: kGrey)),
        ),
      Card(
        margin: const EdgeInsets.only(top: 12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Table(columnWidths: const {
            0: FlexColumnWidth(2)
          }, children: [
            TableRow(children: [const SizedBox(), Text(l.trNow, style: head), Text(l.trNew, style: head)]),
            for (final (key, label, a, b) in rows)
              TableRow(children: [
                Padding(
                    key: ValueKey('tr-row-$key'), padding: const EdgeInsets.symmetric(vertical: 4), child: Text(label)),
                Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(a == null ? '—' : '$a')),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('$b', style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ]),
            TableRow(children: [
              Text(l.trSize),
              Text(now == null ? '—' : formatSize(now.bytes)),
              Text(formatSize(next.bytes), style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('tr-confirm'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: const Color(0xFFDC2626)),
        onPressed: tr.confirm,
        child: Text(l.trReplace),
      ),
      const SizedBox(height: 8),
      _cancel(l, tr),
    ];
  }
}

/// Kamera ile QR okuma; ilk geçerli kodla geri döner.
class _ScanScreen extends StatefulWidget {
  const _ScanScreen();

  @override
  State<_ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<_ScanScreen> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.trScan)),
      body: MobileScanner(
        onDetect: (capture) {
          if (_done) return;
          final v = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
          if (v == null) return;
          _done = true;
          Navigator.pop(context, v);
        },
        errorBuilder: (context, error) => Center(
          child: Padding(padding: const EdgeInsets.all(24), child: Text(l.trCameraError, textAlign: TextAlign.center)),
        ),
      ),
    );
  }
}
