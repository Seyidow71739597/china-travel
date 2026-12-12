import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'transfer_core.dart';
import 'transfer_io.dart';

/// Aktarılan ayarlar SharedPreferences'ta (diğer anahtarlara dokunulmaz).
class PrefsTransferStore implements TransferStore {
  @override
  Future<Map<String, String>> read() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return {
      for (final k in p.getKeys())
        if (isTransferKey(k) && p.get(k) is String) k: p.getString(k)!,
    };
  }

  @override
  Future<void> replace(Map<String, String> values) async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where(isTransferKey).toList()) {
      if (!values.containsKey(k)) await p.remove(k);
    }
    for (final e in values.entries) {
      if (!await p.setString(e.key, e.value)) throw StateError('prefs ${e.key}');
    }
  }
}

const _channel = MethodChannel('china_travel/storage');

Future<int?> _deviceFreeBytes() async {
  try {
    return await _channel.invokeMethod<int>('freeBytes');
  } catch (_) {
    return null; // bilinmiyor: denetim atlanır
  }
}

Future<String> _deviceDocs() async => (await getApplicationDocumentsDirectory()).path.replaceAll('\\', '/');

class DeviceTransferEngine implements TransferEngine {
  DeviceTransferEngine({Future<String> Function()? docsDir, TransferStore? store, Future<int?> Function()? freeBytes})
      : _docs = docsDir ?? _deviceDocs,
        _store = store ?? PrefsTransferStore(),
        _free = freeBytes ?? _deviceFreeBytes;

  final Future<String> Function() _docs;
  final TransferStore _store;
  final Future<int?> Function() _free;

  @override
  bool get supported => true;

  @override
  Future<SendSession> send({required String app}) async =>
      TransferSender.start(docsDir: await _docs(), store: _store, app: app);

  @override
  Future<ReceiveSession> receiver() async => TransferReceiver(docsDir: await _docs(), store: _store, freeBytes: _free);

  @override
  Future<TransferSummary> localSummary() async {
    final docs = await _docs();
    final files = <TransferFile>[];
    for (final d in transferDirs) {
      final dir = Directory('$docs/$d');
      if (!await dir.exists()) continue;
      await for (final f in dir.list(recursive: true)) {
        if (f is File) {
          files.add(TransferFile(
              path: f.path.replaceAll('\\', '/').substring(docs.length + 1), size: await f.length(), sha256: ''));
        }
      }
    }
    return TransferSummary.of(await _store.read(), files);
  }

  @override
  Future<bool> recover() async => TransferReceiver.recover(docsDir: await _docs(), store: _store);
}

TransferEngine createTransferEngine() => DeviceTransferEngine();
