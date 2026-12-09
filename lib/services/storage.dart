import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';
import '../models/plan.dart';

/// Yerler, plan ve dil/harita ayarı telefonda saklanır (sunucu yok, internetsiz de açılır).
class Storage {
  static const _placesKey = 'places_v3';
  static const _planKey = 'plan_v3';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<Object?> _json(String key) async {
    final raw = (await _prefs).getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null; // bozuk kayıt
    }
  }

  Future<List<Place>> loadPlaces() async {
    try {
      final j = await _json(_placesKey);
      if (j is! List) return [];
      return j.map((e) => Place.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaces(List<Place> places) async =>
      (await _prefs).setString(_placesKey, jsonEncode(places.map((p) => p.toJson()).toList()));

  Future<RoutePlan?> loadPlan() async {
    try {
      final j = await _json(_planKey);
      return j is Map<String, dynamic> ? RoutePlan.fromJson(j) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> savePlan(RoutePlan? plan) async {
    final prefs = await _prefs;
    if (plan == null) {
      await prefs.remove(_planKey);
    } else {
      await prefs.setString(_planKey, jsonEncode(plan.toJson()));
    }
  }

  Future<String?> loadSetting(String key) async => (await _prefs).getString(key);

  Future<void> saveSetting(String key, String value) async => (await _prefs).setString(key, value);
}
