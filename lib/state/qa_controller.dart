import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/qa.dart';
import '../services/photo_service.dart';
import '../services/question_import.dart';
import '../services/storage.dart';

/// Karşılaştırmada bir satır: iki ziyaretteki aynı kaynak soru (biri yoksa null).
class CompareRow {
  const CompareRow({required this.sourceId, this.a, this.b});
  final String sourceId;
  final VisitQuestion? a;
  final VisitQuestion? b;

  bool get changed {
    final x = a?.answer, y = b?.answer;
    if (x == null || y == null) return true;
    return x.value != y.value || x.status != y.status;
  }
}

/// Arama sonucu: hangi ziyaretin hangi sorusu.
class QaHit {
  const QaHit({required this.visitId, required this.questionId});
  final String visitId;
  final String questionId;
}

/// Bekleyen takip: ziyaret ve sorusu.
class FollowUpItem {
  const FollowUpItem(this.visit, this.question);
  final Visit visit;
  final VisitQuestion question;
}

/// Soru kütüphanesi, yerlere atanan sorular ve ziyaret geçmişi.
/// Yerleri yalnızca kimlikle bilir; soru üretmez, her soru kullanıcının yazdığıdır.
class QaController extends ChangeNotifier {
  QaController({required Storage storage, required PhotoService photos})
      : _storage = storage,
        _photos = photos;

  static const _uuid = Uuid();
  final Storage _storage;
  final PhotoService _photos;

  List<QuestionTemplate> _templates = [];
  List<QuestionGroup> groups = [];
  List<LocationQuestion> _assigned = [];
  List<Visit> _visits = [];

  Future<void> load() async {
    final d = await _storage.loadQa();
    _templates = [...d.templates];
    groups = [...d.groups];
    _assigned = [...d.locationQuestions];
    _visits = [...d.visits];
    notifyListeners();
  }

  Future<void>? _writing;

  /// Bekleyen yazmalar diske geçene kadar bekler (tam aktarımdan önce).
  Future<void> settle() async {
    while (_writing != null) {
      await _writing;
    }
  }

  bool _dirty = false;

  /// Ekran hemen yenilenir; yazma toplu yapılır: bir yazma sürerken gelen değişiklikler bir sonraki
  /// tek yazmaya katılır. Dönen future, o ana kadarki her değişiklik diske yazılınca tamamlanır.
  Future<void> _save() {
    notifyListeners();
    _dirty = true;
    return _writing ??= _flush();
  }

  Future<void> _flush() async {
    try {
      while (_dirty) {
        _dirty = false;
        await _storage.saveQa(
            QaData(templates: _templates, groups: groups, locationQuestions: _assigned, visits: _visits));
      }
    } finally {
      _writing = null;
    }
  }

  DateTime get _now => DateTime.now();

  // ---- Soru kütüphanesi ----

  /// Kütüphanedeki etkin sorular, kullanıcının sırasıyla.
  List<QuestionTemplate> get libraryQuestions => [
        for (final t in _templates)
          if (t.active && t.inLibrary) t
      ]..sort((a, b) => a.order.compareTo(b.order));

  /// Silinen (arşivlenen) kütüphane soruları, en son silinen önce.
  List<QuestionTemplate> get archivedQuestions => [
        for (final t in _templates)
          if (!t.active && t.inLibrary) t
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  QuestionTemplate? templateById(String id) {
    for (final t in _templates) {
      if (t.id == id) return t;
    }
    return null;
  }

  QuestionGroup? groupById(String id) {
    for (final g in groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  int get _nextOrder => _templates.fold(-1, (m, t) => t.order > m ? t.order : m) + 1;

  static bool _needsOptions(AnswerType t) => t == AnswerType.singleChoice || t == AnswerType.multiChoice;

  /// Boş başlıkta ya da iki seçenekten azı olan seçim sorusunda null.
  /// [locationOnly] verilirse soru kütüphanede görünmez, yalnızca o yere atanır.
  Future<QuestionTemplate?> createTemplate({
    required String title,
    required AnswerType type,
    String description = '',
    List<String> options = const [],
    String? groupId,
    List<String> tags = const [],
    QuestionPriority priority = QuestionPriority.none,
    bool required = false,
    String? locationOnly,
    String unit = '',
    String reject = '',
    String accept = '',
  }) async {
    final opts = [
      for (final o in options)
        if (o.trim().isNotEmpty) ChoiceOption(_uuid.v4(), o.trim()),
    ];
    if (title.trim().isEmpty || (_needsOptions(type) && opts.length < 2)) return null;
    final now = _now;
    final t = QuestionTemplate(
      id: _uuid.v4(),
      title: title.trim(),
      description: description.trim(),
      type: type,
      options: _needsOptions(type) ? opts : const [],
      groupId: groupId,
      tags: [
        for (final x in tags)
          if (x.trim().isNotEmpty) x.trim()
      ],
      priority: priority,
      required: required,
      unit: type == AnswerType.number ? unit.trim() : '',
      reject: reject.trim(),
      accept: accept.trim(),
      inLibrary: locationOnly == null,
      order: _nextOrder,
      createdAt: now,
      updatedAt: now,
    );
    _templates.add(t);
    if (locationOnly != null) _addAssignment(locationOnly, t.id);
    await _save();
    return t;
  }

  static String _norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Kütüphanede (arşiv hariç) aynı metinli soru var mı.
  bool hasQuestion(String title, {String reject = '', String accept = ''}) {
    final n = _norm(title), r = _norm(reject), a = _norm(accept);
    return libraryQuestions.any((q) => _norm(q.title) == n && _norm(q.reject) == r && _norm(q.accept) == a);
  }

  /// Belgeden onaylanan sorular tek kayıtla eklenir. [items]: (bölüm → etiket, soru metni).
  /// Aynı adlı grup varsa ona, yoksa yeni gruba. Eklenen soru sayısı.
  Future<int> importQuestions({
    required String groupName,
    required AnswerType type,
    required List<QuestionImportItem> items,
  }) async {
    final name = groupName.trim();
    final now = _now;
    String? groupId;
    if (name.isNotEmpty) {
      groupId = groups.where((g) => _norm(g.name) == _norm(name)).firstOrNull?.id;
      if (groupId == null) {
        final g = QuestionGroup(id: _uuid.v4(), name: name, description: '', createdAt: now, updatedAt: now);
        groups.add(g);
        groupId = g.id;
      }
    }
    var order = _nextOrder;
    var n = 0;
    for (final it in items) {
      final (section, text) = (it.section, it.text);
      if (text.trim().isEmpty) continue;
      _templates.add(QuestionTemplate(
        id: _uuid.v4(),
        title: text.trim(),
        description: '',
        type: type,
        options: const [],
        groupId: groupId,
        tags: [if (section.trim().isNotEmpty) section.trim()],
        priority: QuestionPriority.none,
        required: false,
        inLibrary: true,
        order: order++,
        createdAt: now,
        updatedAt: now,
        reject: it.reject.trim(),
        accept: it.accept.trim(),
      ));
      n++;
    }
    await _save();
    return n;
  }

  /// Sorunun yeni hâli (aynı id). Seçenek ve başlık kuralları [createTemplate] ile aynı.
  /// Boş seçenekler atılır; idsiz (yeni) seçeneğe id verilir.
  List<ChoiceOption> _cleanOptions(List<ChoiceOption> options) => [
        for (final o in options)
          if (o.label.trim().isNotEmpty) ChoiceOption(o.id.isEmpty ? _uuid.v4() : o.id, o.label.trim()),
      ];

  Future<bool> updateTemplate(QuestionTemplate t) async {
    final i = _templates.indexWhere((x) => x.id == t.id);
    final opts = _cleanOptions(t.options);
    if (i < 0 || t.title.trim().isEmpty || (_needsOptions(t.type) && opts.length < 2)) return false;
    _templates[i] = t.copyWith(
        title: t.title.trim(), options: opts, unit: t.type == AnswerType.number ? t.unit.trim() : '', updatedAt: _now);
    await _save();
    return true;
  }

  Future<QuestionTemplate?> duplicateTemplate(String id) async {
    final src = templateById(id);
    if (src == null) return null;
    final now = _now;
    final copy = QuestionTemplate(
      id: _uuid.v4(),
      title: src.title,
      description: src.description,
      type: src.type,
      options: [for (final o in src.options) ChoiceOption(_uuid.v4(), o.label)],
      groupId: src.groupId,
      tags: src.tags,
      priority: src.priority,
      required: src.required,
      order: _nextOrder,
      createdAt: now,
      updatedAt: now,
    );
    _templates.add(copy);
    await _save();
    return copy;
  }

  /// Silme: soru arşivlenir (eski ziyaretlerin anlık görüntüleri durur), yer atamaları kalkar.
  Future<void> archiveTemplate(String id) async {
    final i = _templates.indexWhere((x) => x.id == id);
    if (i < 0) return;
    _templates[i] = _templates[i].copyWith(active: false, updatedAt: _now);
    _assigned.removeWhere((a) => a.templateId == id);
    await _save();
  }

  /// Arşivden geri alır; eski sırasına döner. Eski yer atamaları geri gelmez.
  Future<void> restoreTemplate(String id) async {
    final i = _templates.indexWhere((x) => x.id == id);
    if (i < 0 || _templates[i].active) return;
    _templates[i] = _templates[i].copyWith(active: true, updatedAt: _now);
    await _save();
  }

  Future<void> reorderTemplates(List<String> ids) async {
    for (var k = 0; k < ids.length; k++) {
      final i = _templates.indexWhere((x) => x.id == ids[k]);
      if (i >= 0) _templates[i] = _templates[i].copyWith(order: k);
    }
    await _save();
  }

  // ---- Gruplar ----

  Future<QuestionGroup?> createGroup(String name, {String description = ''}) async {
    if (name.trim().isEmpty) return null;
    final now = _now;
    final g = QuestionGroup(
        id: _uuid.v4(), name: name.trim(), description: description.trim(), createdAt: now, updatedAt: now);
    groups.add(g);
    await _save();
    return g;
  }

  Future<void> updateGroup(String id, {String? name, String? description}) async {
    final i = groups.indexWhere((g) => g.id == id);
    if (i < 0 || (name != null && name.trim().isEmpty)) return;
    groups[i] = groups[i].copyWith(name: name?.trim(), description: description?.trim(), updatedAt: _now);
    await _save();
  }

  /// Grup silinir; soruları grupsuz kalır.
  Future<void> deleteGroup(String id) async {
    groups.removeWhere((g) => g.id == id);
    _templates = [for (final t in _templates) t.groupId == id ? t.copyWith(groupId: () => null) : t];
    await _save();
  }

  // ---- Yer soruları ----

  List<LocationQuestion> _assignmentsOf(String locationId) => [
        for (final a in _assigned)
          if (a.locationId == locationId) a
      ]..sort((a, b) => a.order.compareTo(b.order));

  /// Yere atanmış etkin sorular, yerdeki sırayla.
  List<QuestionTemplate> questionsFor(String locationId) => [
        for (final a in _assignmentsOf(locationId))
          if (templateById(a.templateId) case final t? when t.active) t,
      ];

  List<String> locationsUsing(String templateId) => {
        for (final a in _assigned)
          if (a.templateId == templateId) a.locationId
      }.toList();

  void _addAssignment(String locationId, String templateId) {
    final mine = _assignmentsOf(locationId);
    if (mine.any((a) => a.templateId == templateId)) return;
    final order = mine.isEmpty ? 0 : mine.last.order + 1;
    _assigned.add(LocationQuestion(id: _uuid.v4(), locationId: locationId, templateId: templateId, order: order));
  }

  Future<void> assign(String locationId, List<String> templateIds) async {
    for (final id in templateIds) {
      if (templateById(id) != null) _addAssignment(locationId, id);
    }
    await _save();
  }

  Future<void> unassign(String locationId, String templateId) async {
    _assigned.removeWhere((a) => a.locationId == locationId && a.templateId == templateId);
    await _save();
  }

  Future<void> reorderLocation(String locationId, List<String> templateIds) async {
    _assigned = [
      for (final a in _assigned)
        a.locationId == locationId && templateIds.contains(a.templateId)
            ? a.copyWith(order: templateIds.indexOf(a.templateId))
            : a,
    ];
    await _save();
  }

  /// «Yalnız bu yer için düzenle»: [edited] kopyalanıp yalnızca bu yere özel soru olur,
  /// yerdeki atama kopyaya geçer; kütüphanedeki asıl soru ve diğer yerler değişmez.
  Future<QuestionTemplate?> editForLocationOnly(String locationId, QuestionTemplate edited) async {
    final i = _assigned.indexWhere((a) => a.locationId == locationId && a.templateId == edited.id);
    if (i < 0 || edited.title.trim().isEmpty) return null;
    final now = _now;
    final copy = edited.copyWith(
        id: _uuid.v4(),
        title: edited.title.trim(),
        options: _cleanOptions(edited.options),
        inLibrary: false,
        createdAt: now,
        updatedAt: now,
        order: _nextOrder);
    _templates.add(copy);
    _assigned[i] = _assigned[i].copyWith(templateId: copy.id);
    await _save();
    return copy;
  }

  /// Silinen yerlerin atamaları kalkar; ziyaretler (yer adının kopyasıyla) kalır.
  Future<void> pruneLocations(Set<String> existing) async {
    final before = _assigned.length;
    _assigned.removeWhere((a) => !existing.contains(a.locationId));
    if (_assigned.length != before) await _save();
  }

  // ---- Ziyaretler ----

  Visit? visitById(String id) {
    for (final v in _visits) {
      if (v.id == id) return v;
    }
    return null;
  }

  List<Visit> get visits => List.unmodifiable(_visits);

  /// Yerin ziyaretleri, en yeni önce.
  List<Visit> visitsFor(String locationId) => [
        for (final v in _visits)
          if (v.locationId == locationId) v
      ]..sort((a, b) {
          final c = b.plannedAt.compareTo(a.plannedAt);
          return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
        });

  /// Yerin o anki soruları kopyalanarak ziyaret açılır. [start] false ise planlanan ziyaret.
  Future<Visit> startVisit(String locationId, String locationName,
      {String title = '', DateTime? plannedAt, bool start = true}) async {
    final now = _now;
    final qs = questionsFor(locationId);
    final v = Visit(
      id: _uuid.v4(),
      locationId: locationId,
      locationName: locationName,
      title: title.trim(),
      plannedAt: plannedAt ?? now,
      startedAt: start ? now : null,
      status: start ? VisitStatus.inProgress : VisitStatus.planned,
      createdAt: now,
      updatedAt: now,
      questions: [for (var k = 0; k < qs.length; k++) VisitQuestion.snapshot(qs[k], id: _uuid.v4(), order: k)],
    );
    final used = {for (final q in qs) q.id};
    _templates = [for (final t in _templates) used.contains(t.id) ? t.copyWith(lastUsedAt: now) : t];
    _visits.add(v);
    await _save();
    return v;
  }

  /// Yer seçmeden görüşme: seçilen kütüphane soruları (kütüphane sırasıyla) kopyalanır, hemen başlar.
  Future<Visit> startFreeVisit({String title = '', required List<String> templateIds}) async {
    final now = _now;
    final ids = templateIds.toSet();
    final qs = libraryQuestions.where((q) => ids.contains(q.id)).toList();
    final v = Visit(
      id: _uuid.v4(),
      locationId: '',
      locationName: '',
      title: title.trim(),
      plannedAt: now,
      startedAt: now,
      status: VisitStatus.inProgress,
      createdAt: now,
      updatedAt: now,
      questions: [for (var k = 0; k < qs.length; k++) VisitQuestion.snapshot(qs[k], id: _uuid.v4(), order: k)],
    );
    _templates = [for (final t in _templates) ids.contains(t.id) ? t.copyWith(lastUsedAt: now) : t];
    _visits.add(v);
    await _save();
    return v;
  }

  /// Satyn alyş liniýasyndan duşuşyk: soraglar taýýar gelýär (soragnama wersiýasyndan), täze id we tertip berilýär.
  Future<Visit> startLinkedVisit(
      {required String title, required VisitLink link, required List<VisitQuestion> questions}) async {
    final now = _now;
    final v = Visit(
      id: _uuid.v4(),
      locationId: '',
      locationName: '',
      title: title.trim(),
      plannedAt: now,
      startedAt: now,
      status: VisitStatus.inProgress,
      createdAt: now,
      updatedAt: now,
      proc: link,
      questions: [
        for (final (k, q) in questions.indexed)
          VisitQuestion(
            id: _uuid.v4(),
            sourceId: q.sourceId,
            title: q.title,
            description: q.description,
            type: q.type,
            options: q.options,
            priority: q.priority,
            required: q.required,
            order: k,
            reject: q.reject,
            accept: q.accept,
            formQuestionId: q.formQuestionId,
          ),
      ],
    );
    _visits.add(v);
    await _save();
    return v;
  }

  /// Bir liniýanyň duşuşyklary, täzeden köne.
  List<Visit> lineVisits(String lineId) => [
        for (final v in _visits)
          if (v.proc?.lineId == lineId) v
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  void _replaceVisit(Visit v) {
    final i = _visits.indexWhere((x) => x.id == v.id);
    if (i >= 0) _visits[i] = v.copyWith(updatedAt: _now);
  }

  Future<void> setVisitStatus(String id, VisitStatus status) async {
    final v = visitById(id);
    if (v == null) return;
    final now = _now;
    _replaceVisit(v.copyWith(
      status: status,
      startedAt: status == VisitStatus.inProgress && v.startedAt == null ? () => now : null,
      endedAt: () => status == VisitStatus.completed || status == VisitStatus.cancelled ? (v.endedAt ?? now) : null,
    ));
    await _save();
  }

  Future<void> updateVisit(String id, {String? title, String? notes, DateTime? plannedAt}) async {
    final v = visitById(id);
    if (v == null) return;
    _replaceVisit(v.copyWith(title: title?.trim(), notes: notes, plannedAt: plannedAt));
    await _save();
  }

  /// Ziyaret ve fotoğraf dosyaları silinir; Kitaphana belgelerine dokunulmaz.
  Future<void> deleteVisit(String id) async {
    final v = visitById(id);
    if (v == null) return;
    _visits.removeWhere((x) => x.id == id);
    await _save();
    for (final q in v.questions) {
      for (final a in q.answer.attachments) {
        if (a.kind == AttachmentKind.photo && a.photoPath != null) await _photos.delete(a.photoPath!);
      }
    }
  }

  // ---- Cevaplar ----

  QuestionAnswer? answerOf(String visitId, String questionId) {
    for (final q in visitById(visitId)?.questions ?? const <VisitQuestion>[]) {
      if (q.id == questionId) return q.answer;
    }
    return null;
  }

  /// Tamamlanan ya da ýatyrylan ziyaretin cevapları kilitlidir (takip alanları hariç).
  bool isLocked(String visitId) {
    final s = visitById(visitId)?.status;
    return s == VisitStatus.completed || s == VisitStatus.cancelled;
  }

  Future<void> _editAnswer(String visitId, String questionId, QuestionAnswer Function(QuestionAnswer) f,
      {bool followUp = false}) async {
    final v = visitById(visitId);
    if (v == null || (!followUp && isLocked(visitId))) return;
    _replaceVisit(v.copyWith(questions: [
      for (final q in v.questions) q.id == questionId ? q.copyWith(answer: f(q.answer).copyWith(updatedAt: _now)) : q,
    ]));
    await _save();
  }

  /// Değer verilince «degişli däl» işareti kalkar.
  Future<void> setAnswer(String visitId, String questionId, AnswerValue? value) =>
      _editAnswer(visitId, questionId, (a) => a.copyWith(value: () => value, notApplicable: false));

  /// ✓/✗ kararı; [Verdict.none] kaldırır.
  Future<void> setVerdict(String visitId, String questionId, Verdict verdict) =>
      _editAnswer(visitId, questionId, (a) => a.copyWith(verdict: verdict));

  Future<void> setNotApplicable(String visitId, String questionId, bool on) =>
      _editAnswer(visitId, questionId, (a) => a.copyWith(notApplicable: on));

  Future<void> setNote(String visitId, String questionId, String note) =>
      _editAnswer(visitId, questionId, (a) => a.copyWith(note: note));

  Future<void> setFollowUp(String visitId, String questionId,
          {bool? on, DateTime? Function()? date, String? note, bool? done}) =>
      _editAnswer(visitId, questionId,
          (a) => a.copyWith(followUp: on, followUpDate: date, followUpNote: note, followUpDone: done),
          followUp: true);

  Future<void> addPhotos(String visitId, String questionId, PhotoSource source) async {
    if (isLocked(visitId)) return;
    final paths = await _photos.pick(source);
    if (paths.isEmpty) return;
    final now = _now;
    await _editAnswer(
        visitId,
        questionId,
        (a) => a.copyWith(attachments: [
              ...a.attachments,
              for (final p in paths)
                AnswerAttachment(id: _uuid.v4(), kind: AttachmentKind.photo, photoPath: p, createdAt: now),
            ]));
  }

  /// Hazır ekler (ör. wideo) eklenir; kilitli ziyarette değişmez.
  Future<void> addAttachments(String visitId, String questionId, List<AnswerAttachment> atts) =>
      _editAnswer(visitId, questionId, (a) => a.copyWith(attachments: [...a.attachments, ...atts]));

  Future<void> setAttachmentCaption(String visitId, String questionId, String attachmentId, String caption) =>
      _editAnswer(
          visitId,
          questionId,
          (a) => a.copyWith(attachments: [
                for (final x in a.attachments) x.id == attachmentId ? x.copyWith(caption: caption.trim()) : x,
              ]));

  /// Ziyaretlerin kullandığı foto/wideo dosyaları (kullanılmayan wideoları temizlemek için).
  Set<String> referencedMedia() => {
        for (final v in _visits)
          for (final q in v.questions)
            for (final x in q.answer.attachments)
              if (x.photoPath != null) x.photoPath!,
      };

  /// Kitaphana belgeleri yalnızca kimlikle bağlanır (kopya yok); aynı belge iki kez eklenmez.
  Future<void> attachDocuments(String visitId, String questionId, List<String> documentIds) {
    final now = _now;
    return _editAnswer(visitId, questionId, (a) {
      final have = {
        for (final x in a.attachments)
          if (x.documentId != null) x.documentId
      };
      final add = <AnswerAttachment>[];
      for (final d in documentIds) {
        if (have.add(d)) {
          add.add(AnswerAttachment(id: _uuid.v4(), kind: AttachmentKind.document, documentId: d, createdAt: now));
        }
      }
      return a.copyWith(attachments: [...a.attachments, ...add]);
    });
  }

  /// Belge ekinde yalnızca bağlantı kalkar; fotoğraf ekinde dosya da silinir.
  Future<void> removeAttachment(String visitId, String questionId, String attachmentId) async {
    AnswerAttachment? gone;
    await _editAnswer(visitId, questionId, (a) {
      gone = a.attachments.where((x) => x.id == attachmentId).firstOrNull;
      return a.copyWith(attachments: [
        for (final x in a.attachments)
          if (x.id != attachmentId) x
      ]);
    });
    final g = gone;
    if (g != null && g.kind == AttachmentKind.photo && g.photoPath != null) await _photos.delete(g.photoPath!);
  }

  /// Açık takipler, tarihi yakın olan önce (tarihsizler sonda).
  List<FollowUpItem> get pendingFollowUps {
    final out = [
      for (final v in _visits)
        for (final q in v.questions)
          if (q.answer.followUp && !q.answer.followUpDone) FollowUpItem(v, q),
    ];
    out.sort((x, y) {
      final a = x.question.answer.followUpDate, b = y.question.answer.followUpDate;
      if (a == null || b == null) return a == null ? (b == null ? 0 : 1) : -1;
      return a.compareTo(b);
    });
    return out;
  }

  // ---- Karşılaştırma ve arama ----

  /// İki ziyaret aynı kaynak soru id'siyle eşlenir (başlık değişse de).
  List<CompareRow> compare(String visitA, String visitB) {
    final a = visitById(visitA), b = visitById(visitB);
    if (a == null || b == null) return const [];
    String key(VisitQuestion q) => q.sourceId ?? 'q:${q.id}';
    final bByKey = {for (final q in b.questions) key(q): q};
    final rows = <CompareRow>[];
    for (final q in a.questions) {
      rows.add(CompareRow(sourceId: key(q), a: q, b: bByKey.remove(key(q))));
    }
    for (final q in bByKey.values) {
      rows.add(CompareRow(sourceId: key(q), b: q));
    }
    return rows;
  }

  static String _answerText(VisitQuestion q) => switch (q.answer.value) {
        TextValue(:final text) => text,
        NumberValue(:final value, :final unit) => '$value $unit',
        ChoiceValue(:final optionId) => q.options.where((o) => o.id == optionId).map((o) => o.label).join(' '),
        MultiChoiceValue(:final optionIds) =>
          q.options.where((o) => optionIds.contains(o.id)).map((o) => o.label).join(' '),
        _ => '',
      };

  /// Soru başlığı/açıklaması, cevap, not, etiket, grup ve yer adında arar.
  List<QaHit> search(String query) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return const [];
    final hits = <QaHit>[];
    // her soru için listede aramamak için bir kez kurulur
    final templates = {for (final t in _templates) t.id: t};
    final groupNames = {for (final g in groups) g.id: g.name};
    for (final v in _visits) {
      final place = v.locationName.toLowerCase().contains(term);
      for (final q in v.questions) {
        final src = templates[q.sourceId];
        final group = groupNames[src?.groupId];
        final fields = [
          q.title,
          q.description,
          _answerText(q),
          q.answer.note,
          q.answer.followUpNote,
          ...?src?.tags,
          group ?? '',
        ];
        if (place || fields.any((f) => f.toLowerCase().contains(term))) {
          hits.add(QaHit(visitId: v.id, questionId: q.id));
        }
      }
    }
    return hits;
  }
}
