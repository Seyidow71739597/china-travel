import 'dart:convert';

import 'package:http/http.dart' as http;

/// Sürümlerin durduğu açık depo (kod orada değil).
const kReleasesUrl = 'https://api.github.com/repos/Seyidow71739597/china-travel-releases/releases/latest';

enum UpdateStatus { upToDate, available, error }

class UpdateInfo {
  final String version;
  final String notes;
  final String apkUrl;
  const UpdateInfo({required this.version, required this.notes, required this.apkUrl});
}

class UpdateResult {
  final UpdateStatus status;
  final UpdateInfo? info;
  const UpdateResult(this.status, [this.info]);
}

List<int> _parts(String v) {
  var s = v.trim();
  if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
  s = s.split('+').first;
  return [for (final p in s.split('.')) int.tryParse(p) ?? 0];
}

/// >0: a daha yeni; 0: aynı; <0: b daha yeni. («v» öneki ve «+build» atılır.)
int compareVersions(String a, String b) {
  final x = _parts(a), y = _parts(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

/// Sürüm notundan «## tk» / «## ru» bölümünü seçer; bölüm yoksa tüm metin.
String notesFor(String body, String lang) {
  final out = <String>[];
  var inSection = false, found = false;
  for (final line in body.split('\n')) {
    final h = RegExp(r'^##\s*(\S+)\s*$').firstMatch(line.trim());
    if (h != null) {
      inSection = h.group(1)!.toLowerCase() == lang;
      found |= inSection;
    } else if (inSection) {
      out.add(line);
    }
  }
  return (found ? out.join('\n') : body).trim();
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  /// Notlar ham (iki dilli) gelir; dil seçimi ekranda [notesFor] ile.
  Future<UpdateResult> check(String currentVersion) async {
    try {
      final res = await _client
          .get(Uri.parse(kReleasesUrl), headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return const UpdateResult(UpdateStatus.error);
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final tag = (j['tag_name'] as String?) ?? '';
      if (compareVersions(tag, currentVersion) <= 0) return const UpdateResult(UpdateStatus.upToDate);
      final assets = (j['assets'] as List?) ?? const [];
      final apk = assets.cast<Map<String, dynamic>>().where((a) => '${a['name']}'.endsWith('.apk')).firstOrNull;
      if (apk == null) return const UpdateResult(UpdateStatus.error);
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      return UpdateResult(
        UpdateStatus.available,
        UpdateInfo(version: version, notes: (j['body'] as String?) ?? '', apkUrl: '${apk['browser_download_url']}'),
      );
    } catch (_) {
      return const UpdateResult(UpdateStatus.error);
    }
  }
}
