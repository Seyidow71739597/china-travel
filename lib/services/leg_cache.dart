import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/leg.dart';
import '../models/travel_mode.dart';

/// Google sonuçlarını telefonda saklar: aynı iki nokta için tekrar sorgu atılmaz,
/// plan yeniden hesaplanınca kota harcanmaz.
class LegCache {
  static const _prefsKey = 'leg_cache_v3';
  static const _maxAge = Duration(days: 30);
  static const _maxEntries = 4000;

  final Map<String, (Leg, DateTime)> _map = {};

  static String _key(TravelMode m, LatLng a, LatLng b) =>
      '${m.name}|${_p(a)}|${_p(b)}';

  static String _p(LatLng x) => '${x.$1.toStringAsFixed(6)},${x.$2.toStringAsFixed(6)}';

  Leg? get(TravelMode mode, LatLng a, LatLng b) {
    final e = _map[_key(mode, a, b)];
    if (e == null) return null;
    if (DateTime.now().difference(e.$2) > _maxAge) return null;
    return e.$1;
  }

  void put(TravelMode mode, LatLng a, LatLng b, Leg leg) {
    if (leg.estimated) return; // tahminleri saklama
    _map[_key(mode, a, b)] = (leg, DateTime.now());
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      m.forEach((k, v) {
        final e = v as Map<String, dynamic>;
        _map[k] = (
          Leg.fromJson(e['leg'] as Map<String, dynamic>),
          DateTime.parse(e['at'] as String),
        );
      });
    } catch (_) {
      _map.clear(); // bozuk önbellek: sıfırla
    }
  }

  Future<void> save() async {
    final now = DateTime.now();
    _map.removeWhere((_, e) => now.difference(e.$2) > _maxAge);
    if (_map.length > _maxEntries) {
      final sorted = _map.entries.toList()
        ..sort((a, b) => a.value.$2.compareTo(b.value.$2));
      for (final e in sorted.take(_map.length - _maxEntries)) {
        _map.remove(e.key);
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_map.map((k, e) =>
          MapEntry(k, {'leg': e.$1.toJson(), 'at': e.$2.toIso8601String()}))),
    );
  }

  Future<void> clear() async {
    _map.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}
