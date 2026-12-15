/// Tam aktarımın yerel ağ taşıması (gönderende `dart:io` HTTP sunucusu) ve alan taraftaki
/// güvenli değiştirme. Alan taraf, yeni veri tamamen indirilip doğrulanmadan eski veriyi silmez.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'transfer_core.dart';

String _randomToken() => base64Url.encode(List.generate(32, (_) => Random.secure().nextInt(256))).replaceAll('=', '');

/// SHA-256 ayrı isolate'te (yüzlerce MB'lık video arayüzü dondurmasın).
Future<String> _sha(File f) {
  final path = f.path;
  return Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());
}

// ---------------------------------------------------------------- gönderen

class TransferSender implements SendSession {
  TransferSender._(this._server, this.invite, this.manifest, this._docs, Duration expiry) {
    _expiry = Timer(expiry, () => _finish(SendPhase.expired));
    _server.listen(_handle);
  }

  final HttpServer _server;
  @override
  final TransferInvite invite;
  @override
  final TransferManifest manifest;
  final String _docs;
  late final Timer _expiry;
  late final Map<String, TransferFile> _byPath = {for (final f in manifest.files) f.path: f};
  @override
  final ValueNotifier<SendState> state = ValueNotifier(const SendState(SendPhase.waiting));
  bool _closed = false;

  /// Anlık görüntü (ayarlar + dosyaların SHA-256'sı) alınır ve sunucu açılır.
  static Future<TransferSender> start({
    required String docsDir,
    required TransferStore store,
    required String app,
    int schema = transferSchema,
    List<String>? hosts,
    Duration expiry = const Duration(minutes: 30),
  }) async {
    final prefs = {for (final e in (await store.read()).entries) e.key: toPortable(e.value, docsDir)};
    final files = <TransferFile>[];
    for (final d in transferDirs) {
      final dir = Directory('$docsDir/$d');
      if (!await dir.exists()) continue;
      await for (final f in dir.list(recursive: true)) {
        if (f is! File) continue;
        final rel = f.path.replaceAll('\\', '/').substring(docsDir.length + 1);
        if (!isSafeRelPath(rel)) continue;
        files.add(TransferFile(path: rel, size: await f.length(), sha256: await _sha(f)));
      }
    }
    files.sort((a, b) => a.path.compareTo(b.path));
    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    final ips = <String>[
      ...hosts ??
          pickHosts([
            for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
              for (final a in i.addresses) (i.name, a.address),
          ]),
    ];
    if (ips.isEmpty) ips.add(InternetAddress.loopbackIPv4.address); // ağ yok: yalnız aynı cihaz
    return TransferSender._(
      server,
      TransferInvite(hosts: ips, port: server.port, token: _randomToken(), app: app, schema: schema),
      TransferManifest(app: app, schema: schema, prefs: prefs, files: files),
      docsDir,
      expiry,
    );
  }

  void _set(SendPhase p, {TransferError? error}) {
    if (state.value.phase == SendPhase.completed || state.value.phase == SendPhase.expired) return;
    state.value = SendState(p, sentBytes: state.value.sentBytes, error: error);
  }

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      if (_closed) {
        res.statusCode = HttpStatus.gone;
      } else if (req.headers.value(HttpHeaders.authorizationHeader) != 'Bearer ${invite.token}') {
        res.statusCode = HttpStatus.unauthorized;
      } else {
        final q = req.uri.queryParameters;
        switch ((req.method, req.uri.path)) {
          case ('GET', '/manifest'):
            _set(SendPhase.sending);
            res.headers.contentType = ContentType.json;
            res.write(jsonEncode({'manifest': manifest.toJson(), 'proof': proof(invite.token, q['nonce'] ?? '')}));
          case ('GET', '/file'):
            final f = _byPath[q['p']];
            if (f == null) {
              res.statusCode = HttpStatus.notFound;
              break;
            }
            _set(SendPhase.sending);
            final m = RegExp(r'^bytes=(\d+)-$').firstMatch(req.headers.value(HttpHeaders.rangeHeader) ?? '');
            final start = m == null ? 0 : int.parse(m.group(1)!).clamp(0, f.size);
            res.statusCode = m == null ? HttpStatus.ok : HttpStatus.partialContent;
            res.contentLength = f.size - start;
            await res.addStream(File('$_docs/${f.path}').openRead(start).map((c) {
              state.value = SendState(state.value.phase, sentBytes: state.value.sentBytes + c.length);
              return c;
            }));
          case ('POST', '/verifying'):
            _set(SendPhase.verifying);
          case ('POST', '/fail'):
            _set(SendPhase.failed,
                error:
                    TransferError.values.where((e) => e.name == q['code']).firstOrNull ?? TransferError.replaceFailed);
          case ('POST', '/done'):
            // önce durum, sonra yanıt: alan taraf «tamam» aldığında gönderen de tamamlanmış olur
            _set(SendPhase.completed);
            _closed = true;
            _expiry.cancel();
            await res.close();
            await _server.close(force: true);
            return;
          default:
            res.statusCode = HttpStatus.notFound;
        }
      }
    } catch (_) {
      // bağlantı koptu: alan taraf kaldığı yerden yeniden ister
    }
    try {
      await res.close();
    } catch (_) {}
  }

  Future<void> _finish(SendPhase p) async {
    if (_closed) return;
    _set(p);
    _closed = true; // anahtar artık geçersiz
    _expiry.cancel();
    await _server.close(force: true);
  }

  /// Oturumu kapatır (iptal); anahtar geçersiz olur.
  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _expiry.cancel();
    await _server.close(force: true);
  }
}

// ---------------------------------------------------------------- alan

class TransferReceiver implements ReceiveSession {
  TransferReceiver({required this.docsDir, required this.store, this.schema = transferSchema, this.freeBytes});

  final String docsDir;
  final TransferStore store;
  final int schema;

  /// Telefonun boş alanı; bilinmiyorsa null (denetim atlanır).
  final Future<int?> Function()? freeBytes;

  @override
  TransferManifest? manifest;
  String? _base;
  String? _token;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 5);

  String get _in => '$docsDir/.transfer_in';
  String get _backup => '$docsDir/.transfer_backup';

  Future<HttpClientResponse> _req(String method, String path) async {
    final r = await _client.openUrl(method, Uri.parse('$_base$path'));
    r.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
    return r.close();
  }

  /// Gönderene bağlanır, kimliğini doğrular, sürümü ve boş alanı denetler. Hiçbir şey silinmez.
  /// Birikip bolmadyk sebäp: gysga, ekranda görkezmek üçin.
  static String _why(Object e) => switch (e) {
        SocketException(:final osError?) => osError.message.trim().isEmpty ? '${osError.errorCode}' : osError.message,
        SocketException(:final message) => message,
        TimeoutException() => 'timeout',
        _ => e.runtimeType.toString(),
      };

  @override
  Future<TransferManifest> connect(TransferInvite inv) async {
    final nonce = _randomToken();
    _token = inv.token;
    // ähli salgylar bir wagtda synanyşylýar: jogap bermeýän salgy beýlekilere garaşdyrmaýar
    final attempts = await Future.wait([
      for (final h in inv.hosts)
        () async {
          final base = 'http://$h:${inv.port}';
          try {
            final r = await _client.openUrl('GET', Uri.parse('$base/manifest?nonce=$nonce'));
            r.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
            final res = await r.close().timeout(const Duration(seconds: 8));
            return (h, base, res, null);
          } catch (e) {
            return (h, base, null, _why(e));
          }
        }(),
    ]);
    final why = <String>[];
    final read = <HttpClientResponse>{};
    try {
      return await _pick(attempts, why, read, nonce, inv);
    } finally {
      // ulanylmadyk jogaplar okalýar: birikmeler açyk galmasyn
      for (final (_, _, res, _) in attempts) {
        if (res != null && !read.contains(res)) unawaited(res.drain<void>().catchError((_) {}));
      }
    }
  }

  Future<TransferManifest> _pick(List<(String, String, HttpClientResponse?, String?)> attempts, List<String> why,
      Set<HttpClientResponse> read, String nonce, TransferInvite inv) async {
    for (final (h, base, res, err) in attempts) {
      if (res == null) {
        why.add('$h — $err');
        continue; // bu salgy ýetip bolmaýar; indikisi
      }
      _base = base;
      read.add(res);
      final body = await utf8.decoder.bind(res).join();
      if (res.statusCode == HttpStatus.unauthorized) throw const TransferException(TransferError.auth);
      if (res.statusCode == HttpStatus.gone) throw const TransferException(TransferError.expired);
      if (res.statusCode != HttpStatus.ok) {
        why.add('$h — HTTP ${res.statusCode}');
        continue;
      }
      final TransferManifest m;
      try {
        final j = jsonDecode(body) as Map<String, dynamic>;
        if (j['proof'] != proof(inv.token, nonce)) throw const TransferException(TransferError.auth);
        m = TransferManifest.fromJson(j['manifest'] as Map<String, dynamic>);
      } on TransferException {
        rethrow;
      } catch (_) {
        throw const TransferException(TransferError.invalidData);
      }
      switch (compatibility(localSchema: schema, remoteSchema: m.schema)) {
        case Compat.updateSender:
          throw TransferException(TransferError.updateSender, m.app);
        case Compat.updateReceiver:
          throw TransferException(TransferError.updateReceiver, m.app);
        case Compat.ok:
      }
      if (m.files.any((f) => !isSafeRelPath(f.path))) throw const TransferException(TransferError.invalidData);
      final free = await freeBytes?.call();
      if (free != null && free < await neededBytes(m)) throw const TransferException(TransferError.noSpace);
      return manifest = m;
    }
    throw TransferException(TransferError.unreachable, why.join('\n'));
  }

  /// İndirilmesi gereken bayt (önceki denemeden kalanlar düşülür) + 20 MB pay.
  Future<int> neededBytes(TransferManifest m) async {
    var have = 0;
    for (final f in m.files) {
      final done = File('$_in/${f.path}');
      final part = File('$_in/${f.path}.part');
      if (await done.exists()) {
        have += await done.length();
      } else if (await part.exists()) {
        have += await part.length();
      }
    }
    return max(0, m.totalBytes - have) + 20 * 1024 * 1024;
  }

  /// Dosyaları geçici klasöre indirir (yarım kalan dosya kaldığı yerden), her birini SHA-256 ile doğrular.
  @override
  Future<void> download({void Function(int done, int total)? onProgress}) async {
    final m = manifest!;
    var done = 0;
    for (final f in m.files) {
      final target = File('$_in/${f.path}');
      if (await target.exists() && await target.length() == f.size && await _sha(target) == f.sha256) {
        done += f.size;
        onProgress?.call(done, m.totalBytes);
        continue;
      }
      await target.parent.create(recursive: true);
      final part = File('${target.path}.part');
      for (var attempt = 0;; attempt++) {
        var offset = await part.exists() ? await part.length() : 0;
        if (offset > f.size) {
          await part.delete();
          offset = 0;
        }
        final HttpClientResponse res;
        try {
          final r = await _client.openUrl('GET', Uri.parse('$_base/file?p=${Uri.encodeQueryComponent(f.path)}'));
          r.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
          if (offset > 0) r.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
          res = await r.close();
        } catch (e) {
          throw TransferException(TransferError.unreachable, '$e');
        }
        if (res.statusCode == HttpStatus.unauthorized) throw const TransferException(TransferError.auth);
        if (res.statusCode == HttpStatus.gone) throw const TransferException(TransferError.expired);
        if (res.statusCode != HttpStatus.ok && res.statusCode != HttpStatus.partialContent) {
          throw TransferException(TransferError.invalidData, 'HTTP ${res.statusCode}');
        }
        if (res.statusCode == HttpStatus.ok) offset = 0;
        final sink = part.openWrite(mode: offset == 0 ? FileMode.write : FileMode.append);
        var got = offset;
        try {
          // bağlantı takılırsa beklemez: kaldığı yerden yeniden denenir
          await for (final c in res.timeout(const Duration(seconds: 30))) {
            sink.add(c);
            got += c.length;
            onProgress?.call(done + got, m.totalBytes);
          }
        } catch (e) {
          await sink.close();
          throw TransferException(TransferError.unreachable, '$e');
        }
        await sink.close();
        if (await part.length() == f.size && await _sha(part) == f.sha256) {
          await part.rename(target.path);
          break;
        }
        await part.delete();
        // kaldığı yerden devam edilen dosya bozuk çıktıysa bir kez baştan indirilir
        if (offset == 0 || attempt > 0) throw TransferException(TransferError.integrity, f.path);
      }
      done += f.size;
      onProgress?.call(done, m.totalBytes);
    }
    // eski denemelerden kalan, bu anlık görüntüde olmayan dosyalar
    final keep = {for (final f in m.files) f.path};
    for (final d in transferDirs) {
      final dir = Directory('$_in/$d');
      if (!await dir.exists()) continue;
      await for (final x in dir.list(recursive: true)) {
        if (x is File && !keep.contains(x.path.replaceAll('\\', '/').substring(_in.length + 1))) await x.delete();
      }
    }
  }

  Future<void> _post(String path) async {
    try {
      await (await _req('POST', path)).drain<void>();
    } catch (_) {}
  }

  /// Eski veriyi yedekler, yenisini yerleştirir, doğrular; ancak sonra yedeği siler.
  /// Hata olursa eski veri geri yüklenir ve [TransferException] atılır.
  /// [crashAfterReplace] yalnız testte: onaydan önce uygulamanın kapanmasını taklit eder.
  @override
  Future<void> apply({void Function(ApplyStep step)? onStep, @visibleForTesting bool crashAfterReplace = false}) async {
    final m = manifest!;
    await recover(docsDir: docsDir, store: store);
    await _post('/verifying');
    onStep?.call(ApplyStep.importing);
    // 1) gelen veri tam mı ve kayıtlar okunur mu
    for (final f in m.files) {
      final x = File('$_in/${f.path}');
      if (!await x.exists() || await x.length() != f.size) throw TransferException(TransferError.integrity, f.path);
    }
    // yalnız aktarılan anahtarlar yazılır (telefona özel ayarlara dokunulmaz)
    final local = {
      for (final e in m.prefs.entries)
        if (isTransferKey(e.key)) e.key: fromPortable(e.value, docsDir),
    };
    for (final e in local.entries) {
      if (e.key.endsWith('_v1') || e.key.endsWith('_v3')) {
        try {
          jsonDecode(e.value);
        } on FormatException {
          throw TransferException(TransferError.invalidData, e.key);
        }
      }
    }
    // 2) yedek
    final backup = Directory(_backup);
    await backup.create(recursive: true);
    await File('$_backup/prefs.json').writeAsString(jsonEncode(await store.read()), flush: true);
    final had = [
      for (final d in transferDirs)
        if (await Directory('$docsDir/$d').exists()) d,
    ];
    await _state('backup', had);
    onStep?.call(ApplyStep.replacing);
    try {
      for (final d in had) {
        await Directory('$docsDir/$d').rename('$_backup/$d');
      }
      await _state('replacing', had);
      // 3) değiştirme
      for (final d in transferDirs) {
        if (await Directory('$_in/$d').exists()) await Directory('$_in/$d').rename('$docsDir/$d');
      }
      await store.replace(local);
      if (crashAfterReplace) return;
      // 4) doğrulama
      onStep?.call(ApplyStep.verifying);
      final now = await store.read();
      if (!mapEquals(now, local)) throw const TransferException(TransferError.replaceFailed, 'prefs');
      for (final f in m.files) {
        final x = File('$docsDir/${f.path}');
        if (!await x.exists() || await x.length() != f.size) {
          throw TransferException(TransferError.replaceFailed, f.path);
        }
      }
    } catch (e) {
      await _restore();
      throw e is TransferException ? e : TransferException(TransferError.replaceFailed, '$e');
    }
    // 5) onay; eski veri ve geçici klasör silinir
    await _state('committed', had);
    await backup.delete(recursive: true);
    if (await Directory(_in).exists()) await Directory(_in).delete(recursive: true);
  }

  Future<void> _state(String phase, List<String> had) =>
      File('$_backup/state.json').writeAsString(jsonEncode({'phase': phase, 'had': had}), flush: true);

  Future<void> _restore() => _restoreAt(docsDir, store);

  static Future<void> _restoreAt(String docs, TransferStore store) async {
    final backup = '$docs/.transfer_backup', incoming = '$docs/.transfer_in';
    final stateFile = File('$backup/state.json');
    final had = <String>[];
    if (await stateFile.exists()) {
      final j = jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>;
      had.addAll([for (final d in j['had'] as List) d as String]);
    }
    for (final d in transferDirs) {
      final cur = Directory('$docs/$d'), old = Directory('$backup/$d');
      final oldExists = await old.exists();
      if (oldExists || !had.contains(d)) {
        // şimdiki klasör yeni veridir: yeniden denemek için geçici klasöre geri konur
        if (await cur.exists()) {
          if (await Directory('$incoming/$d').exists()) {
            await cur.delete(recursive: true);
          } else {
            await Directory(incoming).create(recursive: true);
            await cur.rename('$incoming/$d');
          }
        }
      }
      if (oldExists) await old.rename(cur.path);
    }
    final prefs = File('$backup/prefs.json');
    if (await prefs.exists()) {
      final j = jsonDecode(await prefs.readAsString()) as Map<String, dynamic>;
      await store.replace({for (final e in j.entries) e.key: e.value as String});
    }
    await Directory(backup).delete(recursive: true);
  }

  /// Uygulama açılırken: yarım kalmış değiştirme varsa eski veri geri yüklenir (true).
  static Future<bool> recover({required String docsDir, required TransferStore store}) async {
    final backup = Directory('$docsDir/.transfer_backup');
    if (!await backup.exists()) return false;
    final stateFile = File('${backup.path}/state.json');
    final phase = await stateFile.exists()
        ? (jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>)['phase'] as String?
        : null;
    if (phase == null || phase == 'committed') {
      // yedek tamamlanmadan (hiçbir şey taşınmadan) ya da onaydan sonra kalan klasör
      await backup.delete(recursive: true);
      return false;
    }
    await _restoreAt(docsDir, store);
    return true;
  }

  /// Gönderene doğrulanmış «tamam»; ancak bundan sonra gönderen «tamamlandı» gösterir.
  @override
  Future<void> acknowledge() async {
    final res = await _req('POST', '/done');
    await res.drain<void>();
    _client.close();
  }

  /// Gönderene hata bildirimi (gönderen de hatayı gösterir).
  @override
  Future<void> reportFailure(TransferError code) => _post('/fail?code=${code.name}');

  @override
  void close() => _client.close(force: true);
}
