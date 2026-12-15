import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/procurement.dart';
import '../models/qa.dart';
import '../services/comparison.dart';
import '../services/office/procurement_reports.dart';
import '../services/photo_service.dart';
import '../services/storage.dart';

/// Hat adayı ekleme sonucu.
enum CandidateResult { added, alreadyInLine, inOtherLine, locked }

/// Bir firmanın yer aldığı proje ve hat.
typedef SupplierUse = ({ProcurementProject project, ProductionLine line});

/// Satın alma modülü: şirket profili, projeler, hatlar ve merkezi tedarikçi kaydı.
/// Yerel kayıt `proc_v1`; art arda değişiklikler tek yazmada toplanır.
class ProcurementController extends ChangeNotifier {
  /// [template] ve [group]: Soraglar kütüphanesinden okuma (soru formu kopyaları için).
  ProcurementController({
    required Storage storage,
    required PhotoService photos,
    required QuestionTemplate? Function(String id) template,
    required QuestionGroup? Function(String id) group,
  })  : _storage = storage,
        _photos = photos,
        _template = template,
        _group = group;

  static const _uuid = Uuid();
  final Storage _storage;
  final PhotoService _photos;
  final QuestionTemplate? Function(String id) _template;
  final QuestionGroup? Function(String id) _group;

  CompanyProfile company = const CompanyProfile();
  List<ProcurementProject> _projects = [];
  List<ProductionLine> _lines = [];
  List<Supplier> _suppliers = [];
  List<LineForm> _forms = [];
  List<SupplierSubmission> _subs = [];
  List<Quotation> _quotes = [];
  List<LineEvaluation> _evals = [];
  List<LineDecision> _decisions = [];
  List<ProcMedia> _media = [];

  Future<void> load() async {
    final d = await _storage.loadProc();
    company = d.company;
    _projects = [...d.projects];
    _lines = [...d.lines];
    _suppliers = [...d.suppliers];
    _forms = [...d.forms];
    _subs = [...d.submissions];
    _quotes = [...d.quotes];
    _evals = [...d.evaluations];
    _decisions = [...d.decisions];
    _media = [...d.media];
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

  Future<void> _save() {
    notifyListeners();
    _dirty = true;
    return _writing ??= _flush();
  }

  Future<void> _flush() async {
    try {
      while (_dirty) {
        _dirty = false;
        await _storage.saveProc(ProcData(
            company: company,
            projects: _projects,
            lines: _lines,
            suppliers: _suppliers,
            forms: _forms,
            submissions: _subs,
            quotes: _quotes,
            evaluations: _evals,
            decisions: _decisions,
            media: _media));
      }
    } finally {
      _writing = null;
    }
  }

  DateTime get _now => DateTime.now();

  // ---- Şirket ----

  Future<void> updateCompany(CompanyProfile p) {
    company = p;
    return _save();
  }

  /// Galeriden logo seçer; eski logo dosyası silinir.
  Future<void> pickLogo() async {
    final paths = await _photos.pick(PhotoSource.gallery);
    if (paths.isEmpty) return;
    final old = company.logoPath;
    company = company.copyWith(logoPath: () => paths.first);
    for (final extra in paths.skip(1)) {
      await _photos.delete(extra);
    }
    await _save();
    if (old != null) await _photos.delete(old);
  }

  Future<void> removeLogo() async {
    final old = company.logoPath;
    if (old == null) return;
    company = company.copyWith(logoPath: () => null);
    await _save();
    await _photos.delete(old);
  }

  // ---- Projeler ----

  /// En son oluşturulan önce.
  List<ProcurementProject> get projects => [..._projects]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  List<ProcurementProject> get activeProjects => [
        for (final p in projects)
          if (!p.archived) p
      ];
  List<ProcurementProject> get archivedProjects => [
        for (final p in projects)
          if (p.archived) p
      ];

  ProcurementProject? projectById(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Bu yılın sıradaki referans önerisi: PRJ-2026-001.
  String suggestRefNo() {
    final prefix = 'PRJ-${_now.year}-';
    var max = 0;
    for (final p in _projects) {
      if (p.refNo.startsWith(prefix)) {
        final n = int.tryParse(p.refNo.substring(prefix.length)) ?? 0;
        if (n > max) max = n;
      }
    }
    return '$prefix${(max + 1).toString().padLeft(3, '0')}';
  }

  /// Ad boşsa null.
  Future<ProcurementProject?> createProject(
      {required String name, String description = '', String refNo = '', DateTime? deadline}) async {
    if (name.trim().isEmpty) return null;
    final now = _now;
    final p = ProcurementProject(
      id: _uuid.v4(),
      name: name.trim(),
      description: description.trim(),
      refNo: refNo.trim(),
      deadline: deadline,
      createdAt: now,
      updatedAt: now,
    );
    _projects.add(p);
    await _save();
    return p;
  }

  Future<void> _replace(String id, ProcurementProject Function(ProcurementProject) f) async {
    final i = _projects.indexWhere((p) => p.id == id);
    if (i < 0) return;
    _projects[i] = f(_projects[i]).copyWith(updatedAt: _now);
    await _save();
  }

  /// Boş ad yok sayılır.
  Future<void> updateProject(String id,
          {String? name, String? description, String? refNo, DateTime? Function()? deadline}) =>
      _replace(
          id,
          (p) => p.copyWith(
                name: name == null || name.trim().isEmpty ? null : name.trim(),
                description: description?.trim(),
                refNo: refNo?.trim(),
                deadline: deadline,
              ));

  /// Arşive alınırken önceki durum saklanır (açınca ona döner).
  Future<void> setProjectStatus(String id, ProjectStatus status) => _replace(
      id,
      (p) => status == ProjectStatus.archived && !p.archived
          ? p.copyWith(status: status, statusBeforeArchive: () => p.status)
          : p.copyWith(status: status));

  Future<void> reopenProject(String id) => _replace(
      id,
      (p) => p.archived
          ? p.copyWith(status: p.statusBeforeArchive ?? ProjectStatus.preparation, statusBeforeArchive: () => null)
          : p);

  /// Karşılaştırma para birimi ve elle kurlar; büyük harfe çevrilir, pozitif olmayan kur atılır.
  /// Kilitli projede false.
  Future<bool> setProjectCurrency(String projectId, String currency, Map<String, double> rates) async {
    if (projectById(projectId) == null || isProjectLocked(projectId)) return false;
    final cur = currency.trim().toUpperCase();
    final clean = <String, double>{
      for (final e in rates.entries)
        if (e.value > 0 && e.key.trim().isNotEmpty && e.key.trim().toUpperCase() != cur)
          e.key.trim().toUpperCase(): e.value,
    };
    await _replace(projectId, (p) => p.copyWith(compareCurrency: cur, rates: clean));
    return true;
  }

  /// Tamamlanan ya da arşivdeki projede adaylar değişmez.
  bool isProjectLocked(String projectId) {
    final s = projectById(projectId)?.status;
    return s == ProjectStatus.completed || s == ProjectStatus.archived;
  }

  // ---- Hatlar ----

  /// Projenin etkin hatları, oluşturulma sırasıyla.
  List<ProductionLine> lines(String projectId) => [
        for (final l in _lines)
          if (l.projectId == projectId && !l.archived) l
      ];
  List<ProductionLine> archivedLines(String projectId) => [
        for (final l in _lines)
          if (l.projectId == projectId && l.archived) l
      ];

  ProductionLine? lineById(String id) {
    for (final l in _lines) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Ad boşsa ya da proje yoksa null.
  Future<ProductionLine?> createLine({
    required String projectId,
    required String name,
    String description = '',
    String requirements = '',
    String capacity = '',
    double? budget,
    String currency = '',
  }) async {
    if (name.trim().isEmpty || projectById(projectId) == null) return null;
    final now = _now;
    final l = ProductionLine(
      id: _uuid.v4(),
      projectId: projectId,
      name: name.trim(),
      description: description.trim(),
      requirements: requirements.trim(),
      capacity: capacity.trim(),
      budget: budget,
      currency: currency.trim().toUpperCase(),
      createdAt: now,
      updatedAt: now,
    );
    _lines.add(l);
    await _save();
    return l;
  }

  Future<void> _replaceLine(String id, ProductionLine Function(ProductionLine) f) async {
    final i = _lines.indexWhere((l) => l.id == id);
    if (i < 0) return;
    _lines[i] = f(_lines[i]).copyWith(updatedAt: _now);
    await _save();
  }

  /// Boş ad yok sayılır.
  Future<void> updateLine(String id,
          {String? name,
          String? description,
          String? requirements,
          String? capacity,
          double? Function()? budget,
          String? currency}) =>
      _replaceLine(
          id,
          (l) => l.copyWith(
                name: name == null || name.trim().isEmpty ? null : name.trim(),
                description: description?.trim(),
                requirements: requirements?.trim(),
                capacity: capacity?.trim(),
                budget: budget,
                currency: currency?.trim().toUpperCase(),
              ));

  Future<void> setLineArchived(String id, bool archived) => _replaceLine(id, (l) => l.copyWith(archived: archived));

  /// Hattı, formunu ve aday atamalarını siler; firma kayıtları kalır.
  /// Cevap kaydı olan hat silinmez (false): yalnız arşivlenir.
  Future<bool> deleteLine(String id) async {
    if (_subs.any((s) => s.lineId == id) || _quotes.any((q) => q.lineId == id) || hasDecisions(id)) return false;
    final before = _lines.length;
    _lines.removeWhere((l) => l.id == id);
    _forms.removeWhere((f) => f.lineId == id);
    _evals.removeWhere((e) => e.lineId == id);
    if (_lines.length != before) {
      await _save();
      await _dropMedia(id);
    }
    return true;
  }

  // ---- Adaylar ----

  List<Supplier> candidates(String lineId) => [
        for (final id in lineById(lineId)?.supplierIds ?? const <String>[])
          if (supplierById(id) case final s?) s,
      ];

  /// Firmanın bu projede bulunduğu hat (arşivdeki hatlar dahil).
  ProductionLine? lineOfSupplier(String projectId, String supplierId) {
    for (final l in _lines) {
      if (l.projectId == projectId && l.supplierIds.contains(supplierId)) return l;
    }
    return null;
  }

  /// Kural: bir firma aynı projede yalnız bir hatta.
  Future<CandidateResult> addCandidate(String lineId, String supplierId) async {
    final l = lineById(lineId);
    if (l == null || supplierById(supplierId) == null || isProjectLocked(l.projectId)) {
      return CandidateResult.locked;
    }
    final other = lineOfSupplier(l.projectId, supplierId);
    if (other != null) return other.id == l.id ? CandidateResult.alreadyInLine : CandidateResult.inOtherLine;
    await _replaceLine(lineId, (x) => x.copyWith(supplierIds: [...x.supplierIds, supplierId]));
    return CandidateResult.added;
  }

  /// Proje kilitliyse ya da firmanın bu hatta cevapları varsa false.
  Future<bool> removeCandidate(String lineId, String supplierId) async {
    final l = lineById(lineId);
    if (l == null ||
        isProjectLocked(l.projectId) ||
        hasAnswers(lineId, supplierId) ||
        quotes(lineId, supplierId).isNotEmpty ||
        hasDecisions(lineId)) {
      return false;
    }
    await _replaceLine(lineId, (x) => x.copyWith(supplierIds: [...x.supplierIds]..remove(supplierId)));
    return true;
  }

  // ---- Tedarikçiler ----

  List<Supplier> get _sorted =>
      [..._suppliers]..sort((a, b) => a.details.name.toLowerCase().compareTo(b.details.name.toLowerCase()));
  List<Supplier> get suppliers => [
        for (final s in _sorted)
          if (!s.archived) s
      ];
  List<Supplier> get archivedSuppliers => [
        for (final s in _sorted)
          if (s.archived) s
      ];

  Supplier? supplierById(String id) {
    for (final s in _suppliers) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Ad boşsa null.
  Future<Supplier?> createSupplier(SupplierDetails details) async {
    final d = details.trimmed();
    if (d.name.isEmpty) return null;
    final now = _now;
    final s = Supplier(id: _uuid.v4(), details: d, createdAt: now, updatedAt: now);
    _suppliers.add(s);
    await _save();
    return s;
  }

  Future<void> _replaceSupplier(String id, Supplier Function(Supplier) f) async {
    final i = _suppliers.indexWhere((s) => s.id == id);
    if (i < 0) return;
    _suppliers[i] = f(_suppliers[i]).copyWith(updatedAt: _now);
    await _save();
  }

  /// Boş ad yok sayılır (değişiklik yapılmaz).
  Future<void> updateSupplier(String id, SupplierDetails details) async {
    final d = details.trimmed();
    if (d.name.isEmpty) return;
    await _replaceSupplier(id, (s) => s.copyWith(details: d));
  }

  Future<void> setSupplierArchived(String id, bool archived) =>
      _replaceSupplier(id, (s) => s.copyWith(archived: archived));

  /// Firmanın aday olduğu proje/hatlar (proje oluşturulma sırasıyla).
  List<SupplierUse> supplierUsage(String supplierId) => [
        for (final p in [..._projects]..sort((a, b) => a.createdAt.compareTo(b.createdAt)))
          for (final l in _lines)
            if (l.projectId == p.id && l.supplierIds.contains(supplierId)) (project: p, line: l),
      ];

  /// Bir hatta kullanılan firma silinmez (false); arşivlenebilir.
  Future<bool> deleteSupplier(String id) async {
    if (supplierUsage(id).isNotEmpty) return false;
    _suppliers.removeWhere((s) => s.id == id);
    await _save();
    await _dropMedia(id);
    return true;
  }

  // ---- Soru formu ----

  LineForm _form(String lineId) {
    for (final f in _forms) {
      if (f.lineId == lineId) return f;
    }
    return LineForm(lineId: lineId);
  }

  void _putForm(LineForm f) {
    final i = _forms.indexWhere((x) => x.lineId == f.lineId);
    i < 0 ? _forms.add(f) : _forms[i] = f;
  }

  /// Arşivdeki hatta ya da kilitli projede form değişmez.
  bool formEditable(String lineId) {
    final l = lineById(lineId);
    return l != null && !l.archived && !isProjectLocked(l.projectId);
  }

  String _groupName(String? id) => id == null ? '' : _group(id)?.name ?? '';

  /// Taslaktaki soru kütüphanedeki güncel metni gösterir; soru kütüphaneden kalktıysa kopyası kalır.
  FormQuestion _fresh(FormQuestion q) {
    final t = _template(q.sourceId);
    return t == null ? q : q.refreshedFrom(t, _groupName(t.groupId));
  }

  /// Düzenlenen taslak (güncel metinle); taslak yoksa null.
  List<FormQuestion>? formDraft(String lineId) => _form(lineId).draft?.map(_fresh).toList();

  /// Yayımlanmış sürümler, eskiden yeniye.
  List<QuestionnaireVersion> versions(String lineId) => _form(lineId).versions;

  /// Hattın bütün firmalarına giden sürüm: en son yayımlanan.
  QuestionnaireVersion? currentVersion(String lineId) => versions(lineId).lastOrNull;

  QuestionnaireVersion? versionByNo(String lineId, int no) {
    for (final v in versions(lineId)) {
      if (v.no == no) return v;
    }
    return null;
  }

  /// Taslak yoksa son yayımlanan sürümden açılır (yayımlanan sürüm değişmez).
  Future<bool> _editDraft(String lineId, List<FormQuestion> Function(List<FormQuestion>) change) async {
    if (!formEditable(lineId)) return false;
    final f = _form(lineId);
    final base = f.draft ?? [...?f.versions.lastOrNull?.questions];
    _putForm(f.copyWith(draft: () => change(base)));
    await _save();
    return true;
  }

  /// Aynı kaynak soru daha önce bu hatta kullanıldıysa eski id'si; yoksa yeni.
  String _questionId(String lineId, String sourceId) {
    for (final v in versions(lineId).reversed) {
      for (final q in v.questions) {
        if (q.sourceId == sourceId) return q.id;
      }
    }
    return _uuid.v4();
  }

  List<FormQuestion> _snapshots(String lineId, Iterable<String> templateIds, Set<String> skip) {
    final seen = {...skip};
    return [
      for (final id in templateIds)
        if (_template(id) case final t? when seen.add(id))
          FormQuestion.snapshot(t, id: _questionId(lineId, id), groupName: _groupName(t.groupId)),
    ];
  }

  /// Kütüphaneden soru ekler; formda olan ya da bulunmayan soru atlanır.
  Future<bool> addToForm(String lineId, List<String> templateIds) => _editDraft(
      lineId,
      (d) => [
            ...d,
            ..._snapshots(lineId, templateIds, {for (final q in d) q.sourceId})
          ]);

  Future<bool> removeFromForm(String lineId, String sourceId) => _editDraft(
      lineId,
      (d) => [
            for (final q in d)
              if (q.sourceId != sourceId) q
          ]);

  /// Verilen sıra; listede olmayanlar sona.
  Future<bool> reorderForm(String lineId, List<String> sourceIds) => _editDraft(lineId, (d) {
        int rank(FormQuestion q) {
          final i = sourceIds.indexOf(q.sourceId);
          return i < 0 ? sourceIds.length : i;
        }

        return [...d]..sort((a, b) => rank(a).compareTo(rank(b)));
      });

  Future<bool> setFormRequired(String lineId, String sourceId, bool required) =>
      _editDraft(lineId, (d) => [for (final q in d) q.sourceId == sourceId ? q.copyWith(required: required) : q]);

  /// Taslağı atar; yayımlanmış sürüm aynen kalır.
  Future<void> discardDraft(String lineId) async {
    final f = _form(lineId);
    if (f.draft == null || !formEditable(lineId)) return;
    _putForm(f.copyWith(draft: () => null));
    await _save();
  }

  /// Taslağı yeni sürüm olarak dondurur. Taslak yok ya da boşsa, form kilitliyse null.
  Future<QuestionnaireVersion?> publishForm(String lineId) async {
    final d = formDraft(lineId);
    if (d == null || d.isEmpty || !formEditable(lineId)) return null;
    final f = _form(lineId);
    final v = QuestionnaireVersion(no: f.versions.length + 1, publishedAt: _now, questions: d);
    _putForm(f.copyWith(versions: [...f.versions, v], draft: () => null));
    await _save();
    return v;
  }

  // ---- Firmaya özel ek sorular ----

  List<FormQuestion> extras(String lineId, String supplierId) => [
        for (final e in _form(lineId).extras)
          if (e.supplierId == supplierId) e.question,
      ];

  Future<bool> addExtras(String lineId, String supplierId, List<String> templateIds) async {
    if (!formEditable(lineId)) return false;
    final f = _form(lineId);
    final have = {for (final q in extras(lineId, supplierId)) q.sourceId};
    final added = [
      for (final q in _snapshots(lineId, templateIds, have)) ExtraQuestion(supplierId: supplierId, question: q),
    ];
    _putForm(f.copyWith(extras: [...f.extras, ...added]));
    await _save();
    return true;
  }

  /// Firmaya Word gönderildiyse ek soru silinmez (cevabı gelebilir).
  Future<bool> removeExtra(String lineId, String supplierId, String questionId) async {
    if (!formEditable(lineId) || lastIssue(lineId, supplierId) != null) return false;
    final f = _form(lineId);
    _putForm(f.copyWith(extras: [
      for (final e in f.extras)
        if (!(e.supplierId == supplierId && e.question.id == questionId)) e,
    ]));
    await _save();
    return true;
  }

  // ---- Word gönderimleri ----

  List<FormIssue> issues(String lineId, String supplierId) => [
        for (final i in _form(lineId).issues)
          if (i.supplierId == supplierId) i,
      ];

  FormIssue? lastIssue(String lineId, String supplierId) => issues(lineId, supplierId).lastOrNull;

  /// Firmaya güncel (son yayımlanan) sürümle Word hazırlandığını kaydeder; sürüm yoksa null.
  Future<FormIssue?> recordIssue(String lineId, String supplierId, {String? id, String? documentId}) async {
    final v = currentVersion(lineId);
    if (v == null || lineById(lineId) == null) return null;
    final issue = FormIssue(
      id: id ?? _uuid.v4(),
      supplierId: supplierId,
      versionNo: v.no,
      createdAt: _now,
      documentId: documentId,
    );
    final f = _form(lineId);
    _putForm(f.copyWith(issues: [...f.issues, issue]));
    await _save();
    return issue;
  }

  // ---- Cevaplar ----

  SupplierSubmission? submissionOf(String lineId, String supplierId, int versionNo) {
    for (final s in _subs) {
      if (s.lineId == lineId && s.supplierId == supplierId && s.versionNo == versionNo) return s;
    }
    return null;
  }

  Map<String, QuestionAnswer> answers(String lineId, String supplierId, int versionNo) =>
      submissionOf(lineId, supplierId, versionNo)?.answers ?? const {};

  /// Firmanın cevap verdiği sürümler, artan.
  List<int> answerVersions(String lineId, String supplierId) => [
        for (final s in _subs)
          if (s.lineId == lineId && s.supplierId == supplierId) s.versionNo,
      ]..sort();

  bool hasAnswers(String lineId, String supplierId) =>
      _subs.any((s) => s.lineId == lineId && s.supplierId == supplierId && s.answers.isNotEmpty);

  /// Tek cevabı değiştirir (elle giriş); kilitli projede false.
  Future<bool> _editAnswer(String lineId, String supplierId, int versionNo, String questionId,
      QuestionAnswer Function(QuestionAnswer) f) async {
    final l = lineById(lineId);
    if (l == null || isProjectLocked(l.projectId)) return false;
    final now = _now;
    final old = submissionOf(lineId, supplierId, versionNo) ??
        SupplierSubmission(
            id: _uuid.v4(),
            lineId: lineId,
            supplierId: supplierId,
            versionNo: versionNo,
            createdAt: now,
            updatedAt: now);
    final next = old.copyWith(
      answers: {
        ...old.answers,
        questionId: f(old.answers[questionId] ?? const QuestionAnswer()).copyWith(updatedAt: now)
      },
      updatedAt: now,
    );
    final i = _subs.indexWhere((s) => s.id == old.id);
    i < 0 ? _subs.add(next) : _subs[i] = next;
    await _save();
    return true;
  }

  Future<bool> setAnswerValue(String lineId, String supplierId, int versionNo, String questionId, AnswerValue? v) =>
      _editAnswer(lineId, supplierId, versionNo, questionId, (a) => a.copyWith(value: () => v, notApplicable: false));

  Future<bool> setAnswerNa(String lineId, String supplierId, int versionNo, String questionId, bool on) =>
      _editAnswer(lineId, supplierId, versionNo, questionId, (a) => a.copyWith(notApplicable: on));

  Future<bool> setAnswerNote(String lineId, String supplierId, int versionNo, String questionId, String note) =>
      _editAnswer(lineId, supplierId, versionNo, questionId, (a) => a.copyWith(note: note.trim()));

  /// Cevapları birleştirir: verilen sorular güncellenir, ekler korunur, boş yeni not eski notu silmez.
  /// [documentId] cevabın geldiği belge. Kilitli projede false.
  Future<bool> applyAnswers(String lineId, String supplierId, int versionNo, Map<String, QuestionAnswer> incoming,
      {String? documentId}) async {
    final l = lineById(lineId);
    if (l == null || isProjectLocked(l.projectId)) return false;
    final now = _now;
    final old = submissionOf(lineId, supplierId, versionNo) ??
        SupplierSubmission(
            id: _uuid.v4(),
            lineId: lineId,
            supplierId: supplierId,
            versionNo: versionNo,
            createdAt: now,
            updatedAt: now);
    final merged = {...old.answers};
    for (final e in incoming.entries) {
      final prev = merged[e.key];
      final a = e.value;
      merged[e.key] = (prev ?? const QuestionAnswer()).copyWith(
        value: () => a.value,
        notApplicable: a.notApplicable,
        note: a.note.isEmpty ? prev?.note : a.note,
        verdict: a.verdict == Verdict.none ? null : a.verdict, // Word ✓/✗ getirmeýär: öňküsi galýar
        updatedAt: now,
      );
    }
    final next = old.copyWith(
      answers: merged,
      documentIds: documentId == null || old.documentIds.contains(documentId) ? null : [...old.documentIds, documentId],
      updatedAt: now,
    );
    final i = _subs.indexWhere((s) => s.id == old.id);
    i < 0 ? _subs.add(next) : _subs[i] = next;
    await _save();
    return true;
  }

  // ---- Teklifler ----

  /// Firmanın bu hattaki teklifleri: tarihi yeni olan önce (tarihsizler sonda).
  List<Quotation> quotes(String lineId, String supplierId) => [
        for (final q in _quotes)
          if (q.lineId == lineId && q.supplierId == supplierId) q,
      ]..sort((a, b) {
          final ad = a.date, bd = b.date;
          if (ad != null && bd != null && ad != bd) return bd.compareTo(ad);
          if ((ad == null) != (bd == null)) return ad == null ? 1 : -1;
          return b.createdAt.compareTo(a.createdAt);
        });

  Quotation? quoteById(String id) {
    for (final q in _quotes) {
      if (q.id == id) return q;
    }
    return null;
  }

  /// Yeni teklif ya da düzenleme; para birimleri büyük harfe çevrilir. Kilitli projede null.
  Future<Quotation?> saveQuote(QuoteDraft d) async {
    final l = lineById(d.lineId);
    if (l == null || isProjectLocked(l.projectId)) return null;
    final now = _now;
    final old = d.id == null ? null : quoteById(d.id!);
    final q = Quotation(
      id: old?.id ?? _uuid.v4(),
      lineId: d.lineId,
      supplierId: d.supplierId,
      number: d.number.trim(),
      date: d.date,
      validUntil: d.validUntil,
      total: d.total?.normalized(),
      items: {for (final e in d.items.entries) e.key: e.value.normalized()},
      payment: d.payment.trim(),
      delivery: d.delivery.trim(),
      warranty: d.warranty.trim(),
      notes: d.notes.trim(),
      documentIds: d.documentIds,
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
    );
    final i = old == null ? -1 : _quotes.indexWhere((x) => x.id == old.id);
    i < 0 ? _quotes.add(q) : _quotes[i] = q;
    await _save();
    return q;
  }

  /// Kilitli projede false. Belgeler Kitaphana'da kalır.
  Future<bool> deleteQuote(String id) async {
    final q = quoteById(id);
    final l = q == null ? null : lineById(q.lineId);
    // karar kaydı olan hattın teklifleri geçmişte kalır
    if (l == null || isProjectLocked(l.projectId) || hasDecisions(l.id)) return false;
    _quotes.removeWhere((x) => x.id == id);
    await _save();
    await _dropMedia(id);
    return true;
  }

  // ---- Karşılaştırma ----

  /// Firmanın karşılaştırılan sürümü: cevap verdiği son sürüm, yoksa Word gönderilen, yoksa güncel.
  QuestionnaireVersion? compareVersion(String lineId, String supplierId) {
    final no = answerVersions(lineId, supplierId).lastOrNull ?? lastIssue(lineId, supplierId)?.versionNo;
    return (no == null ? null : versionByNo(lineId, no)) ?? currentVersion(lineId);
  }

  /// Hattın adaylarının sorulara göre karşılaştırması (ek sorular hariç).
  Comparison comparison(String lineId) {
    final ids = [for (final s in candidates(lineId)) s.id];
    final versions = {for (final s in ids) s: compareVersion(lineId, s)};
    return buildComparison(
      supplierIds: ids,
      versions: versions,
      answers: {for (final s in ids) s: versions[s] == null ? const {} : answers(lineId, s, versions[s]!.no)},
    );
  }

  /// Projenin tekliflerinde geçen para birimleri (toplam ve kalemler).
  Set<String> projectCurrencies(String projectId) {
    final lineIds = {
      for (final l in _lines)
        if (l.projectId == projectId) l.id
    };
    return {
      for (final q in _quotes)
        if (lineIds.contains(q.lineId))
          for (final m in [if (q.total != null) q.total!, ...q.items.values])
            if (m.currency.isNotEmpty) m.currency,
    };
  }

  /// Firmanın en yeni teklifi.
  Quotation? latestQuote(String lineId, String supplierId) => quotes(lineId, supplierId).firstOrNull;

  /// Adayların en yeni tekliflerinin toplamı, projenin karşılaştırma para biriminde; çevrilemeyen null.
  Map<String, Money?> comparedPrices(String lineId) {
    final p = projectById(lineById(lineId)?.projectId ?? '');
    return comparablePrices(
      {for (final s in candidates(lineId)) s.id: latestQuote(lineId, s.id)?.totalPrice},
      p?.compareCurrency ?? '',
      p?.rates ?? const {},
    );
  }

  // ---- Değerlendirme ----

  LineEvaluation evaluation(String lineId) {
    for (final e in _evals) {
      if (e.lineId == lineId) return e;
    }
    return LineEvaluation(lineId: lineId);
  }

  Future<bool> _putEval(String lineId, LineEvaluation Function(LineEvaluation) f) async {
    if (!formEditable(lineId)) return false;
    final next = f(evaluation(lineId));
    final i = _evals.indexWhere((e) => e.lineId == lineId);
    i < 0 ? _evals.add(next) : _evals[i] = next;
    await _save();
    return true;
  }

  static bool _validCriterion(Criterion c) => c.name.trim().isNotEmpty && c.weight >= 0 && c.weight <= 100;

  /// Boş ad, negatif ya da 100'den büyük ağırlık ve kilitli hat → null.
  Future<Criterion?> addCriterion(String lineId,
      {required String name,
      double weight = 0,
      ScoreDirection direction = ScoreDirection.higher,
      bool linkPrice = false,
      String? questionId}) async {
    final c = Criterion(
        id: _uuid.v4(),
        name: name.trim(),
        weight: weight,
        direction: direction,
        linkPrice: linkPrice,
        questionId: linkPrice ? null : questionId);
    if (!_validCriterion(c)) return null;
    return await _putEval(lineId, (e) => e.copyWith(criteria: [...e.criteria, c])) ? c : null;
  }

  Future<bool> updateCriterion(String lineId, Criterion c) async {
    final clean = c.copyWith(name: c.name.trim(), questionId: c.linkPrice ? () => null : null);
    if (!_validCriterion(clean)) return false;
    return _putEval(lineId, (e) => e.copyWith(criteria: [for (final x in e.criteria) x.id == c.id ? clean : x]));
  }

  /// Ölçüt ve puanları silinir.
  Future<bool> removeCriterion(String lineId, String id) => _putEval(
      lineId,
      (e) => e.copyWith(
            criteria: [
              for (final x in e.criteria)
                if (x.id != id) x
            ],
            scores: {...e.scores}..remove(id),
          ));

  /// Ölçek 5 ya da 10; puan verildikten sonra değişmez (false).
  Future<bool> setScale(String lineId, int scale) async {
    if ((scale != 5 && scale != 10) || evaluation(lineId).hasScores) return false;
    return _putEval(lineId, (e) => e.copyWith(scale: scale));
  }

  /// [value] null → puan silinir. Ölçek dışı puan → false.
  Future<bool> setScore(String lineId, String criterionId, String supplierId, int? value, {String note = ''}) async {
    final e = evaluation(lineId);
    if (value != null && (value < 1 || value > e.scale)) return false;
    if (!e.criteria.any((c) => c.id == criterionId)) return false;
    return _putEval(lineId, (e) {
      final m = {...?e.scores[criterionId]};
      value == null ? m.remove(supplierId) : m[supplierId] = Score(value, note.trim());
      return e.copyWith(scores: {...e.scores, criterionId: m});
    });
  }

  /// Ölçütün bağlı olduğu değerler (fiyat ya da aynı birimli sayı sorusu); bağ yoksa boş.
  Map<String, double?> criterionValues(String lineId, Criterion c) {
    if (c.linkPrice) return {for (final e in comparedPrices(lineId).entries) e.key: e.value?.amount};
    final qid = c.questionId;
    if (qid == null) return const {};
    final cmp = comparison(lineId);
    for (final r in [...cmp.common, ...cmp.partial]) {
      if (r.q.id == qid) return r.numeric ? r.numbers : {for (final s in cmp.supplierIds) s: null};
    }
    return const {};
  }

  /// Bağlı değerlerden önerilen puanları yazar (notlar korunur); yazılan sayı.
  Future<int> applySuggestions(String lineId, String criterionId) async {
    final e = evaluation(lineId);
    final c = e.criteria.where((x) => x.id == criterionId).firstOrNull;
    if (c == null || !formEditable(lineId)) return 0;
    final sug = suggestScores(criterionValues(lineId, c), c.direction, e.scale);
    if (sug.isEmpty) return 0;
    await _putEval(lineId, (e) {
      final m = {...?e.scores[criterionId]};
      for (final x in sug.entries) {
        m[x.key] = Score(x.value, m[x.key]?.note ?? '');
      }
      return e.copyWith(scores: {...e.scores, criterionId: m});
    });
    return sug.length;
  }

  /// Hattın adayları için ağırlıklı sonuç.
  EvalResult evaluationResult(String lineId) =>
      evaluate(evaluation(lineId), [for (final s in candidates(lineId)) s.id]);

  // ---- Raporlar ----

  /// Hattın rapor anındaki verisi (adaylar, karşılaştırma, teklifler, değerlendirme, karar); hat yoksa null.
  LineReportData? lineReport(String lineId) {
    final line = lineById(lineId);
    if (line == null) return null;
    final sups = candidates(lineId);
    return LineReportData(
      line: line,
      suppliers: sups,
      current: currentVersion(lineId),
      versions: {for (final s in sups) s.id: compareVersion(lineId, s.id)?.no},
      comparison: comparison(lineId),
      quotes: {for (final s in sups) s.id: latestQuote(lineId, s.id)},
      prices: comparedPrices(lineId),
      evaluation: evaluation(lineId),
      result: evaluationResult(lineId),
      decision: decisionOf(lineId),
      history: decisionHistory(lineId),
    );
  }

  // ---- Karar ----

  /// Hattın geçerli kazananı (yeniden açılmamış karar); yoksa null.
  LineDecision? decisionOf(String lineId) {
    for (final d in _decisions) {
      if (d.lineId == lineId && d.active) return d;
    }
    return null;
  }

  /// Bütün kararlar, yeniden eskiye (eklenme sırasına göre).
  List<LineDecision> decisionHistory(String lineId) => [
        for (final d in _decisions.reversed)
          if (d.lineId == lineId) d,
      ];

  /// Karar kaydı (geçerli ya da eski) olan hatta firmalar ve teklifler silinmez.
  bool hasDecisions(String lineId) => _decisions.any((d) => d.lineId == lineId);

  /// Kazananı kaydeder. Aday olmayan firma, geçerli kararı olan hat, arşivdeki hat ya da kilitli proje → null.
  Future<LineDecision?> decide(String lineId, String supplierId,
      {String strengths = '', String weaknesses = '', String notes = ''}) async {
    if (!formEditable(lineId) || decisionOf(lineId) != null) return null;
    if (!candidates(lineId).any((s) => s.id == supplierId)) return null;
    final r = evaluationResult(lineId);
    final d = LineDecision(
      id: _uuid.v4(),
      lineId: lineId,
      supplierId: supplierId,
      decidedAt: _now,
      versionNo: compareVersion(lineId, supplierId)?.no,
      score: r.totals[supplierId],
      scoreComplete: r.complete,
      totals: r.totals,
      price: latestQuote(lineId, supplierId)?.totalPrice,
      strengths: strengths.trim(),
      weaknesses: weaknesses.trim(),
      notes: notes.trim(),
    );
    _decisions.add(d);
    await _save();
    return d;
  }

  /// Kararı gerekçeyle yeniden açar; eski karar geçmişte kalır. Gerekçe boşsa ya da karar yoksa false.
  Future<bool> reopenDecision(String lineId, String reason) async {
    final d = decisionOf(lineId);
    if (d == null || reason.trim().isEmpty || !formEditable(lineId)) return false;
    final i = _decisions.indexWhere((x) => x.id == d.id);
    _decisions[i] = d.reopened(_now, reason.trim());
    await _save();
    return true;
  }

  // ---- Medya (foto, wideo, belge) ----

  /// Kaydın ekleri, eklenme sırasıyla.
  List<AnswerAttachment> media(String ownerId) => [
        for (final m in _media)
          if (m.ownerId == ownerId) m.attachment,
      ];

  /// Proje/hat/teklif ekleri kilitli projede değişmez; firma projeye bağlı değildir. Bilinmeyen kayıt → false.
  bool mediaEditable(String ownerId) {
    if (projectById(ownerId) != null) return !isProjectLocked(ownerId);
    if (lineById(ownerId) != null) return formEditable(ownerId);
    final q = quoteById(ownerId);
    if (q != null) return formEditable(q.lineId);
    return supplierById(ownerId) != null;
  }

  Future<bool> addMedia(String ownerId, List<AnswerAttachment> atts) async {
    if (!mediaEditable(ownerId) || atts.isEmpty) return false;
    _media.addAll([for (final a in atts) ProcMedia(ownerId: ownerId, attachment: a)]);
    await _save();
    return true;
  }

  Future<bool> setMediaCaption(String ownerId, String attachmentId, String caption) async {
    final i = _media.indexWhere((m) => m.ownerId == ownerId && m.attachment.id == attachmentId);
    if (i < 0 || !mediaEditable(ownerId)) return false;
    _media[i] = ProcMedia(ownerId: ownerId, attachment: _media[i].attachment.copyWith(caption: caption.trim()));
    await _save();
    return true;
  }

  /// Foto dosyası da silinir; wideo dosyası paylaşılabildiği için yerinde kalır (Sazlamalar'dan temizlenir).
  Future<bool> removeMedia(String ownerId, String attachmentId) async {
    final i = _media.indexWhere((m) => m.ownerId == ownerId && m.attachment.id == attachmentId);
    if (i < 0 || !mediaEditable(ownerId)) return false;
    final gone = _media.removeAt(i).attachment;
    await _save();
    await _deleteFile(gone);
    return true;
  }

  Future<void> _deleteFile(AnswerAttachment a) async {
    if (a.kind == AttachmentKind.photo && a.photoPath != null) await _photos.delete(a.photoPath!);
  }

  Future<void> _dropMedia(String ownerId) async {
    final gone = [
      for (final m in _media)
        if (m.ownerId == ownerId) m.attachment
    ];
    if (gone.isEmpty) return;
    _media.removeWhere((m) => m.ownerId == ownerId);
    await _save();
    for (final a in gone) {
      await _deleteFile(a);
    }
  }

  Future<bool> addAnswerAttachments(
          String lineId, String supplierId, int versionNo, String questionId, List<AnswerAttachment> atts) =>
      _editAnswer(
          lineId, supplierId, versionNo, questionId, (a) => a.copyWith(attachments: [...a.attachments, ...atts]));

  Future<bool> setAnswerAttachmentCaption(
          String lineId, String supplierId, int versionNo, String questionId, String attachmentId, String caption) =>
      _editAnswer(
          lineId,
          supplierId,
          versionNo,
          questionId,
          (a) => a.copyWith(attachments: [
                for (final x in a.attachments) x.id == attachmentId ? x.copyWith(caption: caption.trim()) : x,
              ]));

  Future<bool> removeAnswerAttachment(
      String lineId, String supplierId, int versionNo, String questionId, String attachmentId) async {
    final gone =
        answers(lineId, supplierId, versionNo)[questionId]?.attachments.where((x) => x.id == attachmentId).firstOrNull;
    final ok = await _editAnswer(
        lineId,
        supplierId,
        versionNo,
        questionId,
        (a) => a.copyWith(attachments: [
              for (final x in a.attachments)
                if (x.id != attachmentId) x
            ]));
    if (ok && gone != null) await _deleteFile(gone);
    return ok;
  }

  /// Satın almanın kullandığı foto/wideo dosyaları.
  Set<String> referencedMedia() => {
        for (final m in _media)
          if (m.attachment.photoPath != null) m.attachment.photoPath!,
        for (final s in _subs)
          for (final a in s.answers.values)
            for (final x in a.attachments)
              if (x.photoPath != null) x.photoPath!,
      };
}
