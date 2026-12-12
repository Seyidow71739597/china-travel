import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/attachment.dart';
import '../models/library.dart';
import '../models/place.dart';
import '../models/plan.dart';
import '../models/procurement.dart';
import '../models/qa.dart';
import '../models/trip.dart';

/// Yerler, plan ve dil/harita ayarı telefonda saklanır (sunucu yok, internetsiz de açılır).
class Storage {
  static const _placesKey = 'places_v3';
  static const _planKey = 'plan_v3';
  static const _attachmentsKey = 'attachments_v1';
  static const _tripKey = 'trip_v1';
  static const _libraryKey = 'library_v1';
  static const _qaKey = 'qa_v1';
  static const _procKey = 'proc_v1';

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

  /// Eski Faýllar kaydı; yalnızca kütüphaneye bir kez taşımak için okunur.
  Future<List<Attachment>> loadAttachments() async {
    try {
      final j = await _json(_attachmentsKey);
      if (j is! List) return [];
      return j.map((e) => Attachment.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Kütüphane: belgeler, özel kategoriler, yer bağlantıları. Hiç kaydedilmediyse null
  /// (eski belgeler o zaman taşınır); bozuksa boş.
  Future<LibraryData?> loadLibrary() async {
    if (!(await _prefs).containsKey(_libraryKey)) return null;
    try {
      final j = await _json(_libraryKey);
      if (j is! Map<String, dynamic>) return const LibraryData();
      List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
          [for (final e in j[k] as List? ?? const []) f(e as Map<String, dynamic>)];
      return LibraryData(
        docs: list('docs', LibraryDoc.fromJson),
        categories: list('categories', DocCategory.fromJson),
        links: list('links', DocLink.fromJson),
      );
    } catch (_) {
      return const LibraryData();
    }
  }

  Future<void> saveLibrary(LibraryData d) async => (await _prefs).setString(
      _libraryKey,
      jsonEncode({
        'docs': [for (final x in d.docs) x.toJson()],
        'categories': [for (final x in d.categories) x.toJson()],
        'links': [for (final x in d.links) x.toJson()],
      }));

  /// Soru-cevap verisi. Bozuksa ham kayıt `qa_v1_corrupt` altına yedeklenir ve boş döner
  /// (kullanıcının verisi üzerine yazılmadan önce korunur).
  Future<QaData> loadQa() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_qaKey);
    if (raw == null) return const QaData();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
          [for (final e in j[k] as List? ?? const []) f(e as Map<String, dynamic>)];
      return QaData(
        templates: list('templates', QuestionTemplate.fromJson),
        groups: list('groups', QuestionGroup.fromJson),
        locationQuestions: list('locationQuestions', LocationQuestion.fromJson),
        visits: list('visits', Visit.fromJson),
      );
    } catch (_) {
      await prefs.setString('${_qaKey}_corrupt', raw);
      return const QaData();
    }
  }

  /// Okunamayan (bozuk) kayıt yedeği var mı: varsa dosya temizliği yapılmamalı.
  Future<bool> hasCorruptBackup() async {
    final prefs = await _prefs;
    return prefs.getString('${_qaKey}_corrupt') != null || prefs.getString('${_procKey}_corrupt') != null;
  }

  /// Satın alma verisi. Bozuksa ham kayıt `proc_v1_corrupt` altına yedeklenir ve boş döner.
  Future<ProcData> loadProc() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_procKey);
    if (raw == null) return const ProcData();
    try {
      return ProcData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.setString('${_procKey}_corrupt', raw);
      return const ProcData();
    }
  }

  Future<void> saveProc(ProcData d) async => (await _prefs).setString(_procKey, jsonEncode(d.toJson()));

  Future<void> saveQa(QaData d) async => (await _prefs).setString(
      _qaKey,
      jsonEncode({
        'templates': [for (final x in d.templates) x.toJson()],
        'groups': [for (final x in d.groups) x.toJson()],
        'locationQuestions': [for (final x in d.locationQuestions) x.toJson()],
        'visits': [for (final x in d.visits) x.toJson()],
      }));

  Future<TripSettings> loadTrip() async {
    try {
      final j = await _json(_tripKey);
      return j is Map<String, dynamic> ? TripSettings.fromJson(j) : const TripSettings();
    } catch (_) {
      return const TripSettings();
    }
  }

  Future<void> saveTrip(TripSettings t) async => (await _prefs).setString(_tripKey, jsonEncode(t.toJson()));

  Future<String?> loadSetting(String key) async => (await _prefs).getString(key);

  Future<void> saveSetting(String key, String value) async => (await _prefs).setString(key, value);
}

/// Kütüphanenin saklanan hâli.
class LibraryData {
  const LibraryData({this.docs = const [], this.categories = const [], this.links = const []});
  final List<LibraryDoc> docs;

  /// Yalnızca özel kategoriler.
  final List<DocCategory> categories;
  final List<DocLink> links;
}

/// Soru-cevap modülünün saklanan hâli.
class QaData {
  const QaData(
      {this.templates = const [], this.groups = const [], this.locationQuestions = const [], this.visits = const []});
  final List<QuestionTemplate> templates;
  final List<QuestionGroup> groups;
  final List<LocationQuestion> locationQuestions;
  final List<Visit> visits;
}
