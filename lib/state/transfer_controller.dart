import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/transfer/transfer_core.dart';

enum TransferRole { none, sender, receiver }

/// Ekranda gösterilen adım. Gönderen: preparing → waiting → sending → verifying → completed.
/// Alan: connecting → confirm → receiving → importing → replacing → verifying → completed.
enum TransferStep {
  idle,
  preparing,
  waiting,
  connecting,
  confirm,
  sending,
  receiving,
  importing,
  replacing,
  verifying,
  completed,
  failed,
  expired,
}

/// Tam aktarım (tek yönlü klon) oturumu: gönderme ya da alma, ilerleme, hata ve yeniden deneme.
class TransferController extends ChangeNotifier {
  TransferController({
    required TransferEngine engine,
    required Future<String> Function() appVersion,
    required Future<void> Function() beforeSnapshot,
    required Future<void> Function() afterReplace,
  })  : _engine = engine,
        _appVersion = appVersion,
        _beforeSnapshot = beforeSnapshot,
        _afterReplace = afterReplace;

  final TransferEngine _engine;
  final Future<String> Function() _appVersion;
  final Future<void> Function() _beforeSnapshot;
  final Future<void> Function() _afterReplace;

  bool get supported => _engine.supported;

  TransferRole role = TransferRole.none;
  TransferStep step = TransferStep.idle;

  /// Gönderende QR içeriği.
  String? code;

  /// Alanda: gelecek veri ve değiştirilecek mevcut veri.
  TransferSummary? incoming, current;

  /// Gönderenin uygulama sürümü (sürüm uyuşmazlığında hangi telefonun güncelleneceği).
  String? otherApp;

  /// Aktarılan bayt / toplam.
  int done = 0, total = 0;
  int files = 0;

  TransferError? error;

  /// Birikip bolmanda: synanyşylan salgylar we sebäpleri (ekranda görkezilýär).
  String? errorDetail;

  SendSession? _send;
  ReceiveSession? _recv;

  void _go(TransferStep s) {
    step = s;
    notifyListeners();
  }

  void _fail(TransferError e, {String? app, String? detail}) {
    error = e;
    errorDetail = detail;
    if (app != null) otherApp = app;
    _go(TransferStep.failed);
  }

  /// Uygulama açılırken yarım kalmış değiştirmeyi geri alır.
  Future<bool> recover() async {
    try {
      return await _engine.recover();
    } catch (_) {
      return false;
    }
  }

  // ---- gönderen ----

  Future<void> startSend() async {
    await cancel();
    role = TransferRole.sender;
    error = null;
    _go(TransferStep.preparing);
    try {
      await _beforeSnapshot();
      final s = _send = await _engine.send(app: await _appVersion());
      code = s.invite.encode();
      total = s.manifest.totalBytes;
      files = s.manifest.files.length;
      s.state.addListener(_onSendState);
      _go(TransferStep.waiting);
    } catch (e) {
      _fail(e is TransferException ? e.code : TransferError.replaceFailed);
    }
  }

  void _onSendState() {
    final s = _send?.state.value;
    if (s == null) return;
    done = s.sentBytes.clamp(0, total);
    error = s.error;
    _go(switch (s.phase) {
      SendPhase.waiting => TransferStep.waiting,
      SendPhase.sending => TransferStep.sending,
      SendPhase.verifying => TransferStep.verifying,
      SendPhase.completed => TransferStep.completed,
      SendPhase.failed => TransferStep.failed,
      SendPhase.expired => TransferStep.expired,
    });
    if (s.phase == SendPhase.completed || s.phase == SendPhase.expired) code = null; // QR artık geçersiz
  }

  // ---- alan ----

  /// QR okundu: bağlan, doğrula, sürüm ve boş alan denetimi, önizleme. Hiçbir şey silinmez.
  Future<void> receive(String qr) async {
    await cancel();
    role = TransferRole.receiver;
    error = null;
    otherApp = null;
    final inv = TransferInvite.parse(qr.trim());
    if (inv == null) return _fail(TransferError.invalidData);
    otherApp = inv.app;
    _go(TransferStep.connecting);
    try {
      final r = _recv = await _engine.receiver();
      final m = await r.connect(inv);
      incoming = TransferSummary.of(m.prefs, m.files);
      current = await _engine.localSummary();
      total = m.totalBytes;
      files = m.files.length;
      done = 0;
      _go(TransferStep.confirm);
    } on TransferException catch (e) {
      // birikip bolmanda «detail» sebäpdir, wersiýa däl
      e.code == TransferError.unreachable ? _fail(e.code, detail: e.detail) : _fail(e.code, app: e.detail);
    } catch (_) {
      _fail(TransferError.unreachable);
    }
  }

  /// Kullanıcı onayladı: indir, doğrula, eski veriyi yedekle, değiştir, doğrula, onay gönder.
  Future<void> confirm() async {
    final r = _recv;
    if (r == null || r.manifest == null) return;
    error = null;
    _go(TransferStep.receiving);
    try {
      await r.download(onProgress: (d, t) {
        done = d;
        notifyListeners();
      });
      await _beforeSnapshot(); // bekleyen yazmalar yeni verinin üstüne yazılmasın
      await r.apply(
          onStep: (s) => _go(switch (s) {
                ApplyStep.importing => TransferStep.importing,
                ApplyStep.replacing => TransferStep.replacing,
                ApplyStep.verifying => TransferStep.verifying,
              }));
    } on TransferException catch (e) {
      await r.reportFailure(e.code);
      return _fail(e.code, detail: e.code == TransferError.unreachable ? e.detail : null);
    } catch (_) {
      await r.reportFailure(TransferError.replaceFailed);
      return _fail(TransferError.replaceFailed);
    }
    await _afterReplace();
    try {
      await r.acknowledge();
    } catch (_) {
      // veri değiştirildi ve doğrulandı; gönderen kapanmış olabilir
    }
    _recv = null;
    _go(TransferStep.completed);
  }

  /// Hata sonrası: alan taraf aynı oturumla kaldığı yerden devam eder.
  bool get canRetry =>
      role == TransferRole.receiver &&
      _recv?.manifest != null &&
      const {TransferError.unreachable, TransferError.integrity, TransferError.replaceFailed}.contains(error);

  Future<void> retry() => confirm();

  /// Oturumu kapatır; gönderende QR geçersiz olur. Alanda indirilen geçici dosyalar
  /// sonraki deneme için kalır (eski veri hiç değişmemiştir).
  Future<void> cancel() async {
    final s = _send, r = _recv;
    _send = null;
    _recv = null;
    s?.state.removeListener(_onSendState);
    await s?.close();
    r?.close();
    role = TransferRole.none;
    code = null;
    incoming = null;
    current = null;
    done = 0;
    total = 0;
    files = 0;
    error = null;
    errorDetail = null;
    _go(TransferStep.idle);
  }
}
