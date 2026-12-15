/// Tam aktarım (tek yönlü klon) için platformdan bağımsız kurallar: QR daveti, manifest,
/// göreli yollar, aktarılan anahtarlar, sürüm uyumu ve kimlik doğrulama.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Veri şeması sürümü. Kayıt biçimi (model JSON'ları) uyumsuz değişirse artırılır;
/// iki telefonun şeması aynı olmalı.
const transferSchema = 1;

/// Aktarılan dosya klasörleri (uygulama belgeler klasörüne göre).
const transferDirs = ['files', 'photos', 'videos', 'thumbs'];

/// Aktarılan ayar anahtarları: kullanıcı verisi ve kullanıcı ayarları. Güncelleme bayrakları,
/// yol önbelleği ve izin açıklaması bayrağı telefona özeldir.
const _transferKeys = {
  'places_v3',
  'plan_v3',
  'attachments_v1',
  'trip_v1',
  'library_v1',
  'qa_v1',
  'proc_v1',
  'qa_v1_corrupt',
  'proc_v1_corrupt',
  'locale',
  'map_layer',
  'library_view',
  'library_sort',
};

bool isTransferKey(String key) => _transferKeys.contains(key);

const _appToken = '@app/';

/// Göreli yol yalnız izinli klasörlerden biri altında ve yukarı çıkmıyor.
bool isSafeRelPath(String p) {
  if (p.startsWith('/') || p.contains('\\')) return false;
  final parts = p.split('/');
  if (parts.length < 2 || !transferDirs.contains(parts.first)) return false;
  return parts.every((x) => x.isNotEmpty && x != '.' && x != '..');
}

Object? _walk(Object? v, String Function(String) f) => switch (v) {
      String s => f(s),
      List l => [for (final x in l) _walk(x, f)],
      Map m => {for (final e in m.entries) e.key: _walk(e.value, f)},
      _ => v,
    };

String _mapStrings(String raw, String Function(String) f) {
  try {
    return jsonEncode(_walk(jsonDecode(raw), f));
  } on FormatException {
    return f(raw);
  }
}

/// Gönderen: kendi belgeler klasörüyle başlayan yollar `@app/…` olur.
String toPortable(String raw, String docsDir) {
  final prefix = '$docsDir/';
  return _mapStrings(raw, (s) => s.startsWith(prefix) ? '$_appToken${s.substring(prefix.length)}' : s);
}

/// Alan: `@app/…` kendi belgeler klasörüne çevrilir.
String fromPortable(String raw, String docsDir) =>
    _mapStrings(raw, (s) => s.startsWith(_appToken) ? '$docsDir/${s.substring(_appToken.length)}' : s);

/// Kayıtlardaki dosya başvuruları (göreli yol).
Set<String> portableRefs(String raw) {
  final out = <String>{};
  _mapStrings(raw, (s) {
    if (s.startsWith(_appToken)) out.add(s.substring(_appToken.length));
    return s;
  });
  return out;
}

/// QR-a ýazylýan salgylar: VPN (tun, ppp, ipsec) we mobil internet (rmnet, ccmni…) aýrylýar —
/// beýleki telefon olara birigip bilmeýär; Wi-Fi / hotspot salgylary öňde. Hemmesi aýrylsa ählisi galýar.
List<String> pickHosts(List<(String iface, String ip)> all) {
  final usable = [
    for (final (name, ip) in all)
      if (!ip.startsWith('127.')) (name.toLowerCase(), ip),
  ];
  bool vpnOrMobile(String n) =>
      RegExp(r'^(tun|tap|ppp|ipsec|rmnet|v4-rmnet|ccmni|clat|dummy|seth|radio|wwan|pdp)').hasMatch(n);
  bool lan(String n) => RegExp(r'^(wlan|swlan|ap|softap|wifi|wl|eth|en|bt-pan|rndis|usb)').hasMatch(n);
  final kept = [
    for (final h in usable)
      if (!vpnOrMobile(h.$1)) h
  ];
  final list = kept.isEmpty ? usable : kept;
  return [
    for (final (n, ip) in list)
      if (lan(n)) ip,
    for (final (n, ip) in list)
      if (!lan(n)) ip,
  ];
}

enum Compat { ok, updateSender, updateReceiver }

/// Şemalar eşit değilse eski olan telefon güncellenmeli (veri asla eski şemaya indirilmez).
Compat compatibility({required int localSchema, required int remoteSchema}) => localSchema == remoteSchema
    ? Compat.ok
    : (remoteSchema < localSchema ? Compat.updateSender : Compat.updateReceiver);

/// Gönderenin anahtarı bildiğinin kanıtı (alan rastgele [nonce] gönderir).
String proof(String token, String nonce) =>
    Hmac(sha256, utf8.encode(token)).convert(utf8.encode('sender:$nonce')).toString();

/// QR içeriği: yalnız bağlantı bilgisi (adresler, port, tek kullanımlık anahtar, sürümler).
class TransferInvite {
  const TransferInvite(
      {required this.hosts, required this.port, required this.token, required this.app, required this.schema});
  final List<String> hosts;
  final int port;
  final String token;
  final String app;
  final int schema;

  static const _prefix = 'ctx1:';

  String encode() => '$_prefix${base64Url.encode(utf8.encode(jsonEncode({
            'h': hosts,
            'p': port,
            't': token,
            'a': app,
            's': schema,
          })))}';

  static TransferInvite? parse(String code) {
    if (!code.startsWith(_prefix)) return null;
    try {
      final j = jsonDecode(utf8.decode(base64Url.decode(code.substring(_prefix.length)))) as Map<String, dynamic>;
      return TransferInvite(
        hosts: [for (final h in j['h'] as List) h as String],
        port: j['p'] as int,
        token: j['t'] as String,
        app: j['a'] as String,
        schema: j['s'] as int,
      );
    } catch (_) {
      return null;
    }
  }
}

class TransferFile {
  const TransferFile({required this.path, required this.size, required this.sha256});
  final String path;
  final int size;
  final String sha256;

  Map<String, dynamic> toJson() => {'p': path, 'n': size, 'h': sha256};
  factory TransferFile.fromJson(Map<String, dynamic> j) =>
      TransferFile(path: j['p'] as String, size: j['n'] as int, sha256: j['h'] as String);
}

/// Gönderenin anlık görüntüsü: ayarlar (göreli yollarla) ve dosyaların boyut + SHA-256 listesi.
class TransferManifest {
  const TransferManifest({required this.app, required this.schema, required this.prefs, required this.files});
  final String app;
  final int schema;
  final Map<String, String> prefs;
  final List<TransferFile> files;

  int get totalBytes => files.fold(0, (s, f) => s + f.size);

  Map<String, dynamic> toJson() => {
        'app': app,
        'schema': schema,
        'prefs': prefs,
        'files': [for (final f in files) f.toJson()],
      };

  factory TransferManifest.fromJson(Map<String, dynamic> j) => TransferManifest(
        app: j['app'] as String,
        schema: j['schema'] as int,
        prefs: {for (final e in (j['prefs'] as Map).entries) e.key as String: e.value as String},
        files: [for (final f in j['files'] as List) TransferFile.fromJson(f as Map<String, dynamic>)],
      );
}

/// Değiştirilecek verinin özeti (önizleme).
class TransferSummary {
  const TransferSummary({
    required this.places,
    required this.documents,
    required this.questions,
    required this.visits,
    required this.projects,
    required this.suppliers,
    required this.photos,
    required this.videos,
    required this.files,
    required this.bytes,
  });
  final int places, documents, questions, visits, projects, suppliers, photos, videos, files, bytes;

  factory TransferSummary.of(Map<String, String> prefs, List<TransferFile> files) {
    Object? j(String k) {
      try {
        return prefs[k] == null ? null : jsonDecode(prefs[k]!);
      } catch (_) {
        return null;
      }
    }

    int len(Object? v, [String? field]) {
      final x = field == null ? v : (v is Map ? v[field] : null);
      return x is List ? x.length : 0;
    }

    final lib = j('library_v1'), qa = j('qa_v1'), proc = j('proc_v1');
    return TransferSummary(
      places: len(j('places_v3')),
      documents: len(lib, 'docs'),
      questions: len(qa, 'templates'),
      visits: len(qa, 'visits'),
      projects: len(proc, 'projects'),
      suppliers: len(proc, 'suppliers'),
      photos: files.where((f) => f.path.startsWith('photos/')).length,
      videos: files.where((f) => f.path.startsWith('videos/')).length,
      files: files.length,
      bytes: files.fold(0, (s, f) => s + f.size),
    );
  }
}

/// Aktarılan ayarların okunup yazıldığı yer (telefonda SharedPreferences).
abstract class TransferStore {
  /// Yalnız aktarılan anahtarlar.
  Future<Map<String, String>> read();

  /// Aktarılan anahtarlar tam olarak [values] olur (eksikler silinir); diğer anahtarlara dokunulmaz.
  Future<void> replace(Map<String, String> values);
}

enum TransferError {
  unreachable,
  auth,
  expired,
  updateSender,
  updateReceiver,
  noSpace,
  integrity,
  invalidData,
  replaceFailed,
  cancelled,
}

class TransferException implements Exception {
  const TransferException(this.code, [this.detail]);
  final TransferError code;
  final String? detail;
  @override
  String toString() => 'TransferException($code${detail == null ? '' : ': $detail'})';
}

enum SendPhase { waiting, sending, verifying, completed, failed, expired }

@immutable
class SendState {
  const SendState(this.phase, {this.sentBytes = 0, this.error});
  final SendPhase phase;
  final int sentBytes;
  final TransferError? error;
}

/// Alan taraftaki değiştirme adımları (ilerleme ekranı için).
enum ApplyStep { importing, replacing, verifying }

/// Gönderen oturumu: QR daveti, anlık görüntü ve durum.
abstract class SendSession {
  TransferInvite get invite;
  TransferManifest get manifest;
  ValueListenable<SendState> get state;
  Future<void> close();
}

/// Alan oturumu: bağlan → indir → değiştir → onay.
abstract class ReceiveSession {
  TransferManifest? get manifest;
  Future<TransferManifest> connect(TransferInvite inv);
  Future<void> download({void Function(int done, int total)? onProgress});
  Future<void> apply({void Function(ApplyStep step)? onStep});
  Future<void> acknowledge();
  Future<void> reportFailure(TransferError code);
  void close();
}

/// Platform bağımlı kısım (telefonda yerel ağ + dosyalar; web'de desteklenmez).
abstract class TransferEngine {
  bool get supported;

  /// Gönderen anlık görüntüsü ve sunucu.
  Future<SendSession> send({required String app});
  Future<ReceiveSession> receiver();

  /// Bu telefondaki (değiştirilecek) verinin özeti.
  Future<TransferSummary> localSummary();

  /// Yarım kalmış değiştirme varsa eski veriyi geri yükler (true).
  Future<bool> recover();
}
