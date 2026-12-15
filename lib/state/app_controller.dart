import 'dart:async';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/library.dart';
import '../models/leg.dart';
import '../models/map_layer.dart';
import '../models/place.dart';
import '../models/plan.dart';
import '../models/plan_codes.dart';
import '../models/procurement.dart';
import '../models/travel_mode.dart';
import '../models/trip.dart';
import '../services/airports.dart';
import '../services/estimator.dart';
import '../services/geo.dart';
import '../services/china_regions.dart';
import '../models/qa.dart';
import '../services/answer_import.dart';
import '../services/question_import.dart';
import '../services/docx/answer_reader.dart';
import '../services/docx/questionnaire_docx.dart';
import '../services/export_service.dart';
import '../services/office/docx_report.dart';
import '../services/office/pptx_questions.dart';
import '../services/office/pptx_writer.dart';
import '../services/office/procurement_reports.dart';
import '../services/office/xlsx_writer.dart';
import '../services/favicon_service.dart';
import '../services/file_service.dart';
import 'library_controller.dart';
import 'procurement_controller.dart';
import 'transfer_controller.dart';
import '../services/transfer/transfer_core.dart';
import '../services/transfer/transfer_engine.dart';
import 'qa_controller.dart';
import '../services/google_client.dart';
import '../services/leg_cache.dart';
import '../services/link_resolver.dart';
import '../services/location_parser.dart';
import '../services/location_service.dart';
import '../services/photo_service.dart';
import '../services/video_service.dart';
import '../services/nav_links.dart';
import '../services/ors_client.dart';
import '../services/route_client.dart';
import '../services/route_planner.dart';
import '../services/sample_places.dart';
import '../services/storage.dart';
import '../services/thumbnailer.dart';
import '../services/update_installer.dart';
import '../services/update_service.dart';

/// Google Maps'te yol tarifi linki.
String navigationUrl(Place p, TravelMode mode) =>
    'https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lng}'
    '&travelmode=${mode == TravelMode.walking ? 'walking' : 'driving'}';

/// Ekranların konuştuğu tek nesne.
/// Wideo klasörünün özeti.
typedef VideoStorage = ({int count, int bytes, int unusedCount, int unusedBytes});

/// Hazır zawod saparı; git'e girmez (tedarikçi planı açık depoda olmasın). Yoksa Sazlamalar'da buton çıkmaz.
const kTripPresetAsset = 'assets/preset/trip.json';

class AppController extends ChangeNotifier {
  AppController({
    GoogleClient? client,
    LocationService? location,
    String apiKey = const String.fromEnvironment('MAPS_API_KEY'),
    String orsKey = const String.fromEnvironment('ORS_API_KEY'),
    RouteClient? orsClient,
    Future<bool> Function()? reachability,
    Storage? storage,
    PhotoService? photos,
    VideoService? videos,
    FileService? files,
    ExportService? export,
    Thumbnailer? thumbs,
    Future<ChinaRegions> Function()? regionsLoader,
    UpdateService? updates,
    UpdateInstaller? installer,
    Future<String> Function()? appVersion,
    TransferEngine? transferEngine,
    FaviconService? favicons,
    Duration onlineRetryDelay = const Duration(seconds: 3),
  })  : _injectedClient = client,
        _onlineRetryDelay = onlineRetryDelay,
        _updates = updates ?? UpdateService(),
        _installer = installer ?? DeviceUpdateInstaller(),
        _appVersionOf = appVersion ?? _platformVersion,
        _photos = photos ?? DevicePhotoService(),
        _videos = videos ?? DeviceVideoService(),
        _files = files ?? DeviceFileService(),
        _favicons = favicons,
        _export = export ?? DeviceExportService(),
        _regionsLoader = regionsLoader ?? loadChinaRegions,
        _apiKey = apiKey,
        _ors = orsClient ?? (orsKey.isEmpty ? null : OrsClient(key: orsKey)),
        _location = location ?? GeoLocationService(),
        _reachability = reachability,
        _storage = storage ?? Storage() {
    library = LibraryController(storage: _storage, files: _files, thumbs: thumbs)..addListener(notifyListeners);
    qa = QaController(storage: _storage, photos: _photos)..addListener(notifyListeners);
    procurement = ProcurementController(
        storage: _storage, photos: _photos, template: (id) => qa.templateById(id), group: (id) => qa.groupById(id))
      ..addListener(notifyListeners);
    transfer = TransferController(
      engine: transferEngine ?? createTransferEngine(),
      appVersion: _appVersionOf,
      beforeSnapshot: () async {
        await qa.settle();
        await procurement.settle();
      },
      afterReplace: load,
    )..addListener(notifyListeners);
  }

  /// Telefonlar arası tam aktarım (QR); başarıdan sonra bütün veri yeniden yüklenir.
  late final TransferController transfer;

  /// Kitaphana (harita modülünden bağımsız); değişince ekranlar da yenilenir.
  late final LibraryController library;

  /// Soru kütüphanesi, yer soruları ve ziyaretler; yerleri yalnızca kimlikle bilir.
  late final QaController qa;

  /// Satın alma: şirket profili, projeler (soruları `qa` kütüphanesinden kullanır).
  late final ProcurementController procurement;

  final ExportService _export;

  /// Firmaya Word soru formu: hattın güncel (son yayımlanan) sürümü ve firmanın ek soruları.
  /// Dosya Kitaphana'ya eklenir, gönderim kaydedilir. Yayımlanmış sürüm yoksa null.
  Future<({LibraryDoc doc, Uint8List bytes})?> makeQuestionnaireWord(
      String lineId, String supplierId, WordLabels labels,
      {required String fileName}) async {
    final pc = procurement;
    final line = pc.lineById(lineId);
    final project = line == null ? null : pc.projectById(line.projectId);
    final supplier = pc.supplierById(supplierId);
    final version = pc.currentVersion(lineId);
    if (line == null || project == null || supplier == null || version == null) return null;
    final logoPath = pc.company.logoPath;
    final issueId = _uuid.v4();
    final bytes = buildQuestionnaireDocx(QuestionnaireDocData(
      company: pc.company,
      logo: logoPath == null ? null : await _export.read(logoPath),
      projectId: project.id,
      projectName: project.name,
      refNo: project.refNo,
      lineId: line.id,
      lineName: line.name,
      supplierId: supplier.id,
      supplierName: supplier.details.name,
      supplierNameZh: supplier.details.nameZh,
      issueId: issueId,
      version: version,
      extras: pc.extras(lineId, supplierId),
      date: DateTime.now(),
      labels: labels,
    ));
    final name = '${fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim()}.docx';
    final path = await _export.writeAppFile(bytes, 'docx');
    final doc = await library.addGenerated(fileName: name, path: path, size: bytes.length);
    await pc.recordIssue(lineId, supplierId, id: issueId, documentId: doc.id);
    return (doc: doc, bytes: bytes);
  }

  // ---- Raporlar (Word, Excel, PowerPoint); hepsi Kitaphana'ya eklenir ----

  /// Hattın üpjünçisiz soru formu nusgası (güncel sürüm). Gönderim kaydı tutulmaz. Sürüm yoksa null.
  Future<({LibraryDoc doc, Uint8List bytes})?> makeLineTemplateWord(String lineId, WordLabels labels,
      {required String fileName}) async {
    final pc = procurement;
    final line = pc.lineById(lineId);
    final project = line == null ? null : pc.projectById(line.projectId);
    final version = pc.currentVersion(lineId);
    if (line == null || project == null || version == null) return null;
    final logoPath = pc.company.logoPath;
    final bytes = buildQuestionnaireDocx(QuestionnaireDocData(
      company: pc.company,
      logo: logoPath == null ? null : await _export.read(logoPath),
      projectId: project.id,
      projectName: project.name,
      refNo: project.refNo,
      lineId: line.id,
      lineName: line.name,
      supplierId: '',
      supplierName: '',
      issueId: '',
      version: version,
      date: DateTime.now(),
      labels: labels,
    ));
    return _storeReport(bytes, 'docx', fileName);
  }

  /// Firmanın cevap raporu ([versionNo] yoksa karşılaştırılan sürüm). Sürüm yoksa null.
  Future<({LibraryDoc doc, Uint8List bytes})?> makeAnswersWord(String lineId, String supplierId, ReportText t,
      {required String fileName, int? versionNo}) async {
    final pc = procurement;
    final line = pc.lineById(lineId);
    final supplier = pc.supplierById(supplierId);
    final version =
        versionNo == null ? pc.compareVersion(lineId, supplierId) : pc.versionByNo(lineId, versionNo);
    final h = line == null ? null : await _reportHeader(line.projectId);
    if (line == null || supplier == null || version == null || h == null) return null;
    final sub = pc.submissionOf(lineId, supplierId, version.no);
    final doc = answersReport(
        h,
        AnswersReportData(
          line: line,
          supplier: supplier,
          version: version,
          extras: pc.extras(lineId, supplierId),
          answers: sub?.answers ?? const {},
          documents: [for (final id in sub?.documentIds ?? const <String>[]) _docName(id)],
          docName: _docName,
        ),
        t);
    return _storeReport(buildReportDocx(doc), 'docx', fileName);
  }

  /// Teklif raporu; teklif yoksa null.
  Future<({LibraryDoc doc, Uint8List bytes})?> makeQuoteWord(String quoteId, ReportText t,
      {required String fileName}) async {
    final pc = procurement;
    final q = pc.quoteById(quoteId);
    final line = q == null ? null : pc.lineById(q.lineId);
    final supplier = q == null ? null : pc.supplierById(q.supplierId);
    final h = line == null ? null : await _reportHeader(line.projectId);
    if (q == null || line == null || supplier == null || h == null) return null;
    final doc = quoteReport(
        h,
        QuoteReportData(
          line: line,
          supplier: supplier,
          quote: q,
          documents: [for (final id in q.documentIds) _docName(id)],
          media: pc.media(q.id),
        ),
        t);
    return _storeReport(buildReportDocx(doc), 'docx', fileName);
  }

  /// Hattın karar belgesi (karar yoksa bu belirtilir, sıralama yine gösterilir).
  Future<({LibraryDoc doc, Uint8List bytes})?> makeDecisionWord(String lineId, ReportText t,
      {required String fileName}) async {
    final d = procurement.lineReport(lineId);
    final h = d == null ? null : await _reportHeader(d.line.projectId);
    if (d == null || h == null) return null;
    return _storeReport(buildReportDocx(decisionReport(h, d, t)), 'docx', fileName);
  }

  /// Karşılaştırma tablosu: proje özeti + hat başına sayfa ([lineId] verilirse yalnız o hat).
  Future<({LibraryDoc doc, Uint8List bytes})?> makeExcel(String projectId, ReportText t,
      {String? lineId, required String fileName}) async {
    final h = await _reportHeader(projectId);
    if (h == null) return null;
    final sheets = comparisonSheets(h, _reportLines(projectId, lineId), t);
    final bytes = buildXlsx(sheets, title: fileName, creator: h.company.name, created: h.date);
    return _storeReport(bytes, 'xlsx', fileName);
  }

  /// Yönetim sunumu: proje geneli ya da [lineId] verilirse tek hat.
  Future<({LibraryDoc doc, Uint8List bytes})?> makePresentation(String projectId, ReportText t,
      {String? lineId, required String fileName}) async {
    final h = await _reportHeader(projectId);
    if (h == null) return null;
    final slides = presentation(h, _reportLines(projectId, lineId), t, lineOnly: lineId != null);
    final bytes = buildPptx(slides, title: fileName, creator: h.company.name, created: h.date);
    return _storeReport(bytes, 'pptx', fileName);
  }

  Future<ReportHeader?> _reportHeader(String projectId) async {
    final pc = procurement;
    final project = pc.projectById(projectId);
    if (project == null) return null;
    final logoPath = pc.company.logoPath;
    return ReportHeader(
      company: pc.company,
      logo: logoPath == null ? null : await _export.read(logoPath),
      project: project,
      date: DateTime.now(),
    );
  }

  List<LineReportData> _reportLines(String projectId, String? lineId) => [
        for (final l in procurement.lines(projectId))
          if (lineId == null || l.id == lineId)
            if (procurement.lineReport(l.id) case final d?) d,
      ];

  String _docName(String id) => library.byId(id)?.originalFileName ?? '?';

  Future<({LibraryDoc doc, Uint8List bytes})> _storeReport(Uint8List bytes, String ext, String fileName) async {
    final name = '${fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim()}.$ext';
    final path = await _export.writeAppFile(bytes, ext);
    final doc = await library.addGenerated(fileName: name, path: path, size: bytes.length);
    return (doc: doc, bytes: bytes);
  }

  /// Firmanın doldurduğu Word'ü seçtirir, okur ve inceleme listesini hazırlar. Hiçbir cevap kaydedilmez.
  /// Seçilmezse null. Sorun varsa [AnswerImport.problem] dolu ve kopyalanan dosya silinmiş olur.
  Future<AnswerImport?> pickAnswerDocx(String lineId, String supplierId, {required Set<String> placeholders}) async {
    final picked = (await _files.pick()).firstOrNull;
    if (picked == null) return null;
    final pc = procurement;
    Future<AnswerImport> fail(ImportProblem p, {String? other}) async {
      await _files.delete(picked.path);
      return AnswerImport(
          lineId: lineId, supplierId: supplierId, file: picked, problem: p, otherSupplierName: other);
    }

    if (picked.ext != 'docx') return fail(ImportProblem.notDocx);
    final line = pc.lineById(lineId);
    if (line == null || pc.isProjectLocked(line.projectId)) return fail(ImportProblem.locked);
    final bytes = await _export.read(picked.path);
    if (bytes == null) return fail(ImportProblem.unreadable);
    final DocxAnswers doc;
    try {
      doc = readAnswerDocx(bytes, placeholders: placeholders);
    } on FormatException {
      return fail(ImportProblem.unreadable);
    }
    final props = doc.props;
    final docSupplier = props['ct.supplierId'];
    if (docSupplier != null && docSupplier != supplierId) {
      return fail(ImportProblem.otherSupplier, other: pc.supplierById(docSupplier)?.details.name ?? '?');
    }
    final docLine = props['ct.lineId'];
    if (docLine != null && docLine != lineId) return fail(ImportProblem.otherLine);
    final no = int.tryParse(props['ct.version'] ?? '');
    final version = no == null ? pc.currentVersion(lineId) : pc.versionByNo(lineId, no);
    if (version == null) return fail(ImportProblem.unknownVersion);
    if (doc.answers.isEmpty) return fail(ImportProblem.noQuestions);
    return AnswerImport(
      lineId: lineId,
      supplierId: supplierId,
      file: picked,
      versionNo: version.no,
      byRefs: doc.byRefs,
      noProps: docSupplier == null,
      items: buildReview(
        questions: version.questions,
        extras: pc.extras(lineId, supplierId),
        doc: doc,
        existing: pc.answers(lineId, supplierId, version.no),
      ),
    );
  }

  /// Onaylanan cevapları kaydeder, Word'ü Kitaphana'ya ekleyip cevap kaydına bağlar. Kaydedilen cevap sayısı.
  Future<int> confirmAnswerImport(AnswerImport imp, Map<String, QuestionAnswer> chosen) async {
    final f = imp.file;
    // duşuşykdan gelen importda faýl ýok: Kitaphana resminama goşulmaýar
    final doc = f == null ? null : await library.addGenerated(fileName: f.name, path: f.path, size: f.size);
    final ok = await procurement.applyAnswers(imp.lineId, imp.supplierId, imp.versionNo, chosen, documentId: doc?.id);
    return ok ? chosen.length : 0;
  }

  // ---- Satyn alyş duşuşygy ----

  /// Liniýanyň hereketdäki soragnama wersiýasy bilen üpjünçä duşuşyk başlaýar: wersiýanyň soraglary,
  /// soňra üpjünçiniň goşmaça soraglary; ✗/✓ kitaphanadaky şablondan. Wersiýa ýok bolsa null.
  Future<Visit?> startLineVisit(String lineId, String supplierId) async {
    final line = procurement.lineById(lineId);
    final s = procurement.supplierById(supplierId);
    final version = procurement.currentVersion(lineId);
    if (line == null || s == null || version == null) return null;
    VisitQuestion of(FormQuestion f) {
      final t = qa.templateById(f.sourceId);
      return VisitQuestion(
        id: f.id,
        sourceId: f.sourceId,
        title: f.title,
        description: f.description,
        type: f.type,
        options: f.options,
        required: f.required,
        reject: t?.reject ?? '',
        accept: t?.accept ?? '',
        formQuestionId: f.id,
      );
    }

    return qa.startLinkedVisit(
      title: '${s.details.name} — ${line.name}',
      link: VisitLink(lineId: lineId, supplierId: supplierId, versionNo: version.no),
      questions: [
        for (final f in version.questions) of(f),
        for (final f in procurement.extras(lineId, supplierId)) of(f),
      ],
    );
  }

  /// Duşuşygyň jogaplaryny üpjünçiniň soragnamasyna geçirmek üçin syn (Word importy ýaly barlanýar).
  /// Baglanyşyksyz ýa-da liniýasy/wersiýasy ýok duşuşykda null.
  AnswerImport? visitAnswerImport(String visitId) {
    final v = qa.visitById(visitId);
    final link = v?.proc;
    if (v == null || link == null || procurement.lineById(link.lineId) == null) return null;
    final version = procurement.versionByNo(link.lineId, link.versionNo);
    if (version == null) return null;
    final forms = {
      for (final q in version.questions) q.id: (q, false),
      for (final q in procurement.extras(link.lineId, link.supplierId)) q.id: (q, true),
    };
    return AnswerImport(
      lineId: link.lineId,
      supplierId: link.supplierId,
      versionNo: link.versionNo,
      sourceTitle: v.title,
      items: buildVisitReview(
        items: [
          for (final vq in v.questions)
            if (forms[vq.formQuestionId] case final f?) (f.$1, f.$2, vq.answer),
        ],
        existing: procurement.answers(link.lineId, link.supplierId, link.versionNo),
      ),
    );
  }

  /// Liniýa bar, üpjünçi henizem onuň dalaşgäri we taslama gulplanmadyk bolsa geçirip bolýar.
  bool canTransferVisit(String visitId) {
    final link = qa.visitById(visitId)?.proc;
    final line = link == null ? null : procurement.lineById(link.lineId);
    return line != null &&
        !procurement.isProjectLocked(line.projectId) &&
        procurement.candidates(line.id).any((s) => s.id == link!.supplierId);
  }

  /// İnceleme iptal: kopyalanan dosya silinir.
  Future<void> discardAnswerImport(AnswerImport imp) async {
    final f = imp.file;
    if (f != null) await _files.delete(f.path);
  }

  /// PowerPoint seçtirir ve Soraglar'a alınacak soruları okur. Hiçbir şey kaydedilmez; kopya tutulmaz.
  /// Seçilmezse null.
  Future<QuestionImport?> pickQuestionPptx() async {
    final picked = (await _files.pick()).firstOrNull;
    if (picked == null) return null;
    final fileTitle = picked.name.contains('.') ? picked.name.substring(0, picked.name.lastIndexOf('.')) : picked.name;
    try {
      if (picked.ext != 'pptx') return QuestionImport(groupName: fileTitle, problem: QuestionImportProblem.notPptx);
      final bytes = await _export.read(picked.path);
      final PptxQuestions doc;
      try {
        if (bytes == null) throw const FormatException('no bytes');
        doc = readPptxQuestions(bytes);
      } on FormatException {
        return QuestionImport(groupName: fileTitle, problem: QuestionImportProblem.unreadable);
      }
      final name = doc.title.isNotEmpty ? doc.title : fileTitle;
      if (doc.questions.isEmpty) return QuestionImport(groupName: name, problem: QuestionImportProblem.noQuestions);
      return QuestionImport(groupName: name, items: [
        for (final q in doc.questions)
          QuestionImportItem(
              section: q.section,
              text: q.text,
              reject: q.reject,
              accept: q.accept,
              exists: qa.hasQuestion(q.text, reject: q.reject, accept: q.accept)),
      ]);
    } finally {
      await _files.delete(picked.path);
    }
  }

  /// Foto ekleri (kamera bir, galereýa birnäçe); ýatyrylsa boş.
  Future<List<AnswerAttachment>> pickPhotoAttachments(PhotoSource source) async {
    final now = DateTime.now();
    return [
      for (final p in await _photos.pick(source))
        AnswerAttachment(id: _uuid.v4(), kind: AttachmentKind.photo, photoPath: p, createdAt: now),
    ];
  }

  /// Wideo ekleri (göwrümi we dowamlylygy bilen); ýatyrylsa boş.
  Future<List<AnswerAttachment>> pickVideoAttachments(PhotoSource source) async {
    final now = DateTime.now();
    return [
      for (final v in await _videos.pick(source))
        AnswerAttachment(
            id: _uuid.v4(),
            kind: AttachmentKind.video,
            photoPath: v.path,
            size: v.size,
            durationMs: v.durationMs,
            createdAt: now),
    ];
  }

  Future<VideoStorage> videoStorage() async {
    final used = {...qa.referencedMedia(), ...procurement.referencedMedia()};
    final files = await _videos.files();
    final unused = [
      for (final f in files)
        if (!used.contains(f.path)) f
    ];
    return (
      count: files.length,
      bytes: files.fold(0, (s, f) => s + f.size),
      unusedCount: unused.length,
      unusedBytes: unused.fold(0, (s, f) => s + f.size),
    );
  }

  /// Hiçbir ekte kullanılmayan wideo dosyalarını siler; silinen sayı.
  /// Bozuk veri yedeği varsa (kayıtlar tam okunamadı) hiçbir şey silinmez → null.
  Future<int?> cleanUnusedVideos() async {
    if (await _storage.hasCorruptBackup()) return null;
    final used = {...qa.referencedMedia(), ...procurement.referencedMedia()};
    var n = 0;
    for (final f in await _videos.files()) {
      if (used.contains(f.path)) continue;
      await _videos.delete(f.path);
      n++;
    }
    return n;
  }

  /// Dosyayı telefona kaydettirir (sistem penceresi); vazgeçilirse false.
  Future<bool> saveFileAs(String fileName, Uint8List bytes, String mimeType) =>
      _export.saveAs(fileName, bytes, mimeType);

  /// Kitaphana belgesini telefonun dosyalarına kaydettirir. Okunamazsa null, vazgeçilirse false.
  Future<bool?> downloadDocument(LibraryDoc d) async {
    final bytes = await _export.read(d.path);
    if (bytes == null) return null;
    return _export.saveAs(d.originalFileName, bytes, mimeForExt(d.ext));
  }

  /// Bütün Kitaphana tek ZIP olarak (aynı adlar «ad (2).uzantı»). Okunamayan dosya atlanır; hiç yoksa null.
  Future<bool?> downloadLibraryZip() async {
    final archive = Archive();
    final used = <String>{};
    for (final d in library.docs) {
      final bytes = await _export.read(d.path);
      if (bytes == null) continue;
      var name = d.originalFileName;
      final dot = name.lastIndexOf('.');
      final (base, ext) = dot > 0 ? (name.substring(0, dot), name.substring(dot)) : (name, '');
      for (var i = 2; !used.add(name.toLowerCase()); i++) {
        name = '$base ($i)$ext';
      }
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }
    if (archive.isEmpty) return null;
    final zip = Uint8List.fromList(ZipEncoder().encode(archive));
    return _export.saveAs('Kitaphana.zip', zip, mimeForExt('zip'));
  }

  static const _uuid = Uuid();
  static const _locationTimeout = Duration(seconds: 30);

  final GoogleClient? _injectedClient;
  final String _apiKey;

  /// Google anahtarı yokken gerçek yol için OpenRouteService.
  final RouteClient? _ors;
  final LocationService _location;
  final Future<bool> Function()? _reachability;

  /// Açılışta VPN üzerinden ilk istek gecikebilir: olmazsa bu kadar sonra bir kez daha denenir.
  final Duration _onlineRetryDelay;
  final Storage _storage;
  final PhotoService _photos;
  final VideoService _videos;
  final FileService _files;
  final Future<ChinaRegions> Function() _regionsLoader;
  final UpdateService _updates;
  final UpdateInstaller _installer;
  final Future<String> Function() _appVersionOf;
  final LegCache _cache = LegCache();

  static Future<String> _platformVersion() async => (await PackageInfo.fromPlatform()).version;

  GoogleClient? _builtClient;
  String? _builtFor;

  /// Çin sınırı ve eyaletler (haritada çizilir); yüklenemezse null, harita yine açılır.
  ChinaRegions? regions;

  List<Place> places = [];
  RoutePlan? plan;

  /// Varış havalimanı ve ilk hedef.
  TripSettings trip = const TripSettings();

  /// Havalimanından ilk hedefe yol (kart için); ilk hedef yoksa null.
  Leg? arrivalLeg;

  /// Konum izni istenmeden önce açıklama gösterildi mi.
  bool locationExplained = false;

  /// «Meniň ýerim» ile bulunan son konum (GCJ-02); haritada gösterilir, saklanmaz.
  LatLng? myLocation;

  /// Sabit: araba, tek liste (ayarlar ekranında yalnızca dil var).
  final PlanSettings settings = const PlanSettings();
  String localeCode = 'tk';
  MapLayer mapLayer = MapLayer.normal;
  bool planning = false;

  // --- Güncelleme (Ayarlar) ---
  /// Yüklü sürüm («1.0.0»); okunamazsa boş.
  String appVersion = '';
  bool checkingUpdate = false;
  UpdateResult? update;

  /// Açılışta bulunan, kullanıcıya henüz sorulmamış yeni sürüm (pencere için).
  UpdateInfo? updatePrompt;

  /// Güncellemeden sonraki ilk açılışta gösterilecek değişiklik notu.
  UpdateInfo? whatsNew;

  static const _kUpdateDismissed = 'update_dismissed';
  static const _kUpdatePending = 'update_pending';

  /// İndirme sürüyorsa 0..1; yoksa null.
  double? downloadProgress;
  bool downloadFailed = false;

  /// null = henüz bilinmiyor.
  bool? online;
  AppError? lastError;

  bool get hasApiKey => _client != null;

  /// Gerçek yol hesabı: Google varsa Google, yoksa OpenRouteService.
  RouteClient? get _router => _client ?? _ors;

  bool get hasRoadRouting => _router != null;

  GoogleClient? get _client {
    if (_injectedClient != null) return _injectedClient;
    if (_apiKey.isEmpty) return null;
    if (_builtFor != localeCode) {
      _builtClient = GoogleClient(key: _apiKey, languageCode: localeCode == 'tk' ? 'ru' : localeCode);
      _builtFor = localeCode;
    }
    return _builtClient;
  }

  Place? placeById(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> load() async {
    places = await _storage.loadPlaces();
    plan = await _storage.loadPlan();
    await library.load();
    // silinmiş yerlere kalan bağlantılar (geri alma süresi bitti); belgeler kalır
    await library.pruneLocations({for (final p in places) p.id});
    await qa.load();
    await qa.pruneLocations({for (final p in places) p.id});
    await procurement.load();
    final loc = await _storage.loadSetting('locale');
    localeCode = loc == 'ru' ? 'ru' : 'tk';
    final layer = await _storage.loadSetting('map_layer');
    mapLayer = layer == MapLayer.satellite.name ? MapLayer.satellite : MapLayer.normal;
    trip = await _storage.loadTrip();
    locationExplained = await _storage.loadSetting('location_explained') == '1';
    await _cache.load();
    await _refreshArrivalLeg();
    _icons.clear();
    notifyListeners();
    unawaited(syncPlaceIcons());
  }

  // --- Gezi başlangıcı ---

  bool get needsSetup => !trip.setupCompleted;

  /// Gidilmemiş ilk hedef; yoksa null.
  Place? get firstDestination {
    final id = trip.firstDestinationId;
    final p = id == null ? null : placeById(id);
    return p == null || p.visited ? null : p;
  }

  /// Gömülü listedeki havalimanı (WGS-84) uygulama koordinatına (GCJ-02) çevrilir.
  TripSettings tripWithAirport(TripSettings t, Airport a) {
    final g = CoordTransform.wgs84ToGcj02(a.lat, a.lng);
    return t.copyWith(arrivalName: a.name, arrivalCode: a.code, arrival: (g.lat, g.lng));
  }

  /// Kaydeder; başlangıç değişmiş olabilir, plan silinir.
  Future<void> saveTrip(TripSettings t) async {
    trip = t.copyWith(setupCompleted: true);
    await _storage.saveTrip(trip);
    await _refreshArrivalLeg();
    await _clearPlan();
  }

  Future<void> skipSetup() async {
    trip = trip.copyWith(setupCompleted: true);
    await _storage.saveTrip(trip);
    notifyListeners();
  }

  /// Elle başlangıç: telefonun konumu yerine her hesapta bu nokta kullanılır.
  Future<void> setManualStart(LatLng gcj, String name) async {
    trip = trip.copyWith(manualStart: gcj, manualStartName: name);
    await _storage.saveTrip(trip);
    await _clearPlan();
  }

  /// Yeniden telefonun konumundan başla.
  Future<void> clearManualStart() async {
    trip = trip.copyWith(clearManualStart: true);
    await _storage.saveTrip(trip);
    await _clearPlan();
  }

  Future<void> markLocationExplained() async {
    locationExplained = true;
    await _storage.saveSetting('location_explained', '1');
    notifyListeners();
  }

  Future<void> _refreshArrivalLeg() async {
    final a = trip.arrival;
    final f = firstDestination;
    if (a == null || f == null) {
      arrivalLeg = null;
      return;
    }
    final b = (f.lat, f.lng);
    final mode = settings.mode;
    arrivalLeg = _cache.get(mode, a, b) ?? Estimator.estimate(a, b, mode);
    final c = _router;
    if (c == null || !arrivalLeg!.estimated) return;
    try {
      final leg = await c.route(a, b, mode);
      _cache.put(mode, a, b, leg);
      await _cache.save();
      if (trip.arrival == a && firstDestination?.id == f.id) arrivalLeg = leg;
    } catch (_) {
      // tahmin kalır
    }
  }

  /// Havalimanından ilk hedefe araba yol tarifi.
  String? arrivalNavigationUrl() {
    final a = trip.arrival;
    final f = firstDestination;
    if (a == null || f == null) return null;
    return 'https://www.google.com/maps/dir/?api=1&origin=${a.$1},${a.$2}'
        '&destination=${f.lat},${f.lng}&travelmode=driving';
  }

  Future<void> loadRegions() async {
    try {
      regions = await _regionsLoader();
    } catch (e) {
      debugPrint('China regions could not be loaded: $e');
      regions = null;
    }
    notifyListeners();
  }

  /// Yüklü sürümü okur (load'dan ayrı: test ortamında platform kanalı yanıt vermez).
  Future<void> loadAppVersion() async {
    try {
      appVersion = await _appVersionOf();
    } catch (_) {
      appVersion = '';
    }
    notifyListeners();
  }

  /// GitHub'daki son sürümü sorar (yalnızca Ayarlar butonuyla).
  Future<void> checkUpdate() async {
    if (checkingUpdate) return;
    checkingUpdate = true;
    notifyListeners();
    if (appVersion.isEmpty) await loadAppVersion();
    update = await _updates.check(appVersion);
    checkingUpdate = false;
    notifyListeners();
  }

  /// Açılışta: bağlantı, sürüm, güncelleme sonrası not ve (internet varsa) yeni sürüm kontrolü.
  Future<void> startupChecks() async {
    await Future.wait([checkOnline(), loadAppVersion()]);
    final pending = await _storage.loadSetting(_kUpdatePending);
    if (pending != null && pending.isNotEmpty && appVersion.isNotEmpty) {
      final j = jsonDecode(pending) as Map<String, dynamic>;
      final v = '${j['version']}';
      if (compareVersions(appVersion, v) >= 0) {
        whatsNew = UpdateInfo(version: v, notes: '${j['notes']}', apkUrl: '');
      }
    }
    if (online == true && !kIsWeb) {
      await checkUpdate();
      final info = update?.status == UpdateStatus.available ? update!.info : null;
      if (info != null && info.version != await _storage.loadSetting(_kUpdateDismissed)) updatePrompt = info;
    }
    notifyListeners();
  }

  /// «Soňrak»: bu sürüm bir daha açılışta sorulmaz (Sazlamalarda görünür kalır).
  Future<void> dismissUpdatePrompt() async {
    final v = updatePrompt?.version;
    updatePrompt = null;
    notifyListeners();
    if (v != null) await _storage.saveSetting(_kUpdateDismissed, v);
  }

  Future<void> dismissWhatsNew() async {
    whatsNew = null;
    notifyListeners();
    await _storage.saveSetting(_kUpdatePending, '');
  }

  /// Yeni APK'yı indirir ve kurulum ekranını açar; indirme sürerken yeni basış yok sayılır.
  /// Notlar saklanır: yeni sürüm ilk açıldığında «näme üýtgedi» gösterilir.
  Future<void> installUpdate() async {
    final info = update?.info;
    final p = downloadProgress;
    if (info == null || (p != null && p < 1)) return;
    updatePrompt = null;
    // beklenmez: indirme hemen başlasın (çift basış koruması aşağıda senkron)
    unawaited(_storage.saveSetting(_kUpdatePending, jsonEncode({'version': info.version, 'notes': info.notes})));
    downloadFailed = false;
    downloadProgress = 0;
    notifyListeners();
    try {
      await for (final v in _installer.install(info.apkUrl)) {
        downloadProgress = v;
        notifyListeners();
      }
      downloadProgress = 1;
    } catch (_) {
      downloadFailed = true;
      downloadProgress = null;
    }
    notifyListeners();
  }

  // --- Ayarlar ---

  Future<void> setLocale(String code) async {
    localeCode = code == 'ru' ? 'ru' : 'tk';
    await _storage.saveSetting('locale', localeCode);
    notifyListeners();
  }

  Future<void> setMapLayer(MapLayer layer) async {
    mapLayer = layer;
    await _storage.saveSetting('map_layer', layer.name);
    notifyListeners();
  }

  Future<void> checkOnline() async {
    if (kIsWeb) {
      online = true;
    } else {
      final reach = _reachability ?? GoogleClient(key: '').reachable;
      online = await reach();
      if (!online!) {
        if (_onlineRetryDelay > Duration.zero) await Future<void>.delayed(_onlineRetryDelay);
        online = await reach();
      }
    }
    notifyListeners();
  }

  // --- Yerler ---

  Future<void> addPlace(Place p) async {
    places = [...places, p];
    await _placesChanged();
    unawaited(syncPlaceIcons());
  }

  // --- Yerlerin site ikonu ---

  /// null: ikon indirilmez (testler, önizleme); uygulamada main.dart verir.
  final FaviconService? _favicons;
  final _icons = <String, Uint8List>{};
  final _iconFailed = <String>{};
  Future<void>? _iconJob;
  var _iconAgain = false;

  /// Yerin site ikonu (baytlar); yoksa null ve kategori ikonu gösterilir.
  Uint8List? placeIcon(String id) => _icons[id];

  /// Siteli yerlerin ikonlarını eşitler: eksikse indirir, site değiştiyse yeniler, site silindiyse siler.
  /// Çalışırken yeniden çağrılırsa iş bitince bir tur daha döner.
  Future<void> syncPlaceIcons() {
    if (_favicons == null) return Future.value();
    if (_iconJob != null) {
      _iconAgain = true;
      return _iconJob!;
    }
    return _iconJob = () async {
      do {
        _iconAgain = false;
        await _syncIconsOnce(_favicons);
      } while (_iconAgain);
    }()
        .whenComplete(() => _iconJob = null);
  }

  Future<void> _syncIconsOnce(FaviconService service) async {
    for (final p in [...places]) {
      final site = p.website.trim();
      if (p.iconPath.isNotEmpty && p.iconSite == site) {
        if (!_icons.containsKey(p.id)) {
          final b = await _export.read(p.iconPath);
          if (b != null) {
            _icons[p.id] = b;
            notifyListeners();
          }
        }
        continue;
      }
      Favicon? icon;
      if (site.isNotEmpty && _iconFailed.add('${p.id}|$site')) icon = await service.fetch(site);
      if (icon == null && p.iconPath.isEmpty) continue;
      final cur = placeById(p.id);
      if (cur == null || cur.website.trim() != site) continue; // bu arada değişti; sonraki tur
      final path = icon == null ? '' : await _export.writeAppFile(icon.bytes, icon.ext);
      if (cur.iconPath.isNotEmpty) await _files.delete(cur.iconPath);
      if (icon == null) {
        _icons.remove(p.id);
      } else {
        _icons[p.id] = icon.bytes;
        _iconFailed.remove('${p.id}|$site');
      }
      places = [
        for (final x in places) x.id == p.id ? x.copyWith(iconPath: path, iconSite: icon == null ? '' : site) : x
      ];
      await _storage.savePlaces(places);
      notifyListeners();
    }
  }

  /// Gidildi işaretini değiştirir; plan silinmez (yeniden hesapta kalanlar sıralanır).
  Future<void> toggleVisited(String id) async {
    final p = placeById(id);
    if (p != null) await updatePlace(p.copyWith(visited: !p.visited));
  }

  Future<void> addPhoto(String id, PhotoSource source) async {
    final paths = await _photos.pick(source);
    final p = placeById(id);
    if (paths.isEmpty || p == null) return;
    await updatePlace(p.copyWith(photos: [...p.photos, ...paths]));
  }

  Future<void> removePhoto(String id, String path) async {
    final p = placeById(id);
    if (p == null) return;
    await updatePlace(p.copyWith(photos: p.photos.where((x) => x != path).toList()));
    await _photos.delete(path);
  }

  /// Ad, not, kategori, site, gidildi ve fotoğraf planı bozmaz; koordinat ya da süre değişirse plan silinir.
  Future<void> updatePlace(Place p) async {
    final old = placeById(p.id);
    places = [for (final x in places) x.id == p.id ? p : x];
    if (old != null && old.lat == p.lat && old.lng == p.lng && old.visitMinutes == p.visitMinutes) {
      await _storage.savePlaces(places);
      if (old.visited != p.visited) await _refreshArrivalLeg();
      notifyListeners();
    } else {
      await _placesChanged();
    }
    if (old?.website != p.website) unawaited(syncPlaceIcons());
  }

  Future<void> removePlace(String id) async {
    places = places.where((p) => p.id != id).toList();
    await _placesChanged();
  }

  /// Silinen yeri eski sırasına geri koyar (Yzyna al).
  Future<void> restorePlace(Place p, int index) async {
    final list = [...places]..insert(index.clamp(0, places.length), p);
    places = list;
    await _placesChanged();
  }

  Future<void> clearPlaces() async {
    places = [];
    await library.pruneLocations(const {});
    await qa.pruneLocations(const {});
    await _placesChanged();
  }

  /// Deneme için farklı şehirlerden 6 yer ekler.
  Future<void> addSamplePlaces() async {
    places = [
      ...places,
      for (final (name, lat, lng, cat) in kSamplePlaces)
        Place(id: _uuid.v4(), name: name, lat: lat, lng: lng, category: cat),
    ];
    await _placesChanged();
  }

  /// Hazır gezi planı (JSON; koordinatlar WGS-84): yerleri ekler (aynı adlı yer varsa atlar), şehir sırasını,
  /// tarihleri ve varış havalimanını ayarlar. Eklenen yer sayısı.
  Future<int> addTripPreset(String source) async {
    final j = jsonDecode(source) as Map<String, dynamic>;
    LatLng gcj(Map<String, dynamic> m) {
      final g = CoordTransform.wgs84ToGcj02((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble());
      return (g.lat, g.lng);
    }

    String str(Map<String, dynamic> m, String k) => (m[k] as String?) ?? '';
    final names = {for (final p in places) p.name.trim().toLowerCase()};
    final added = <Place>[];
    for (final m in ((j['places'] as List?) ?? const []).cast<Map<String, dynamic>>()) {
      final name = str(m, 'name');
      if (name.isEmpty || !names.add(name.trim().toLowerCase())) continue;
      final (lat, lng) = gcj(m);
      added.add(Place(
        id: _uuid.v4(),
        name: name,
        lat: lat,
        lng: lng,
        category: categoryFromName(m['category']),
        visitMinutes: (m['visitMinutes'] as num?)?.toInt() ?? 60,
        note: str(m, 'note'),
        website: str(m, 'website'),
        address: str(m, 'address'),
        nameEn: str(m, 'nameEn'),
        nameZh: str(m, 'nameZh'),
        addressEn: str(m, 'addressEn'),
        addressZh: str(m, 'addressZh'),
        phone: str(m, 'phone'),
      ));
    }
    DateTime? day(Object? v) => v is String ? DateTime.tryParse(v) : null;
    var t = trip.copyWith(
      stages: [
        for (final m in ((j['stages'] as List?) ?? const []).cast<Map<String, dynamic>>())
          TripStage(name: str(m, 'name'), point: gcj(m)),
      ],
      startDate: day(j['startDate']),
      endDate: day(j['endDate']),
    );
    final airport = kAirports.where((a) => a.code == j['arrivalCode']).firstOrNull;
    if (airport != null) t = tripWithAirport(t, airport);
    places = [...places, ...added];
    await _storage.savePlaces(places);
    await saveTrip(t);
    unawaited(syncPlaceIcons());
    return added.length;
  }

  /// [newIndex]: öğe çıkarıldıktan sonraki yeri (onReorderItem anlamı).
  Future<void> reorderPlaces(int oldIndex, int newIndex) async {
    final list = [...places];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), item);
    places = list;
    await _placesChanged();
  }

  Future<void> _placesChanged() async {
    await _storage.savePlaces(places);
    await _refreshArrivalLeg();
    await _clearPlan();
  }

  Future<void> _clearPlan() async {
    plan = null;
    await _storage.savePlan(null);
    notifyListeners();
  }

  // --- Yer ekleme yardımcıları ---

  Future<List<PlaceCandidate>> search(String q) async {
    final c = _client;
    if (c == null || q.trim().isEmpty) return [];
    try {
      lastError = null;
      return await c.searchText(q.trim());
    } catch (e) {
      lastError = _errorFor(e);
      notifyListeners();
      return [];
    }
  }

  /// Gömülü listede olmayan havalimanı için Google araması; anahtar yoksa boş.
  Future<List<PlaceCandidate>> searchAirportsOnline(String q) {
    final t = q.trim();
    final lower = t.toLowerCase();
    final hasWord = lower.contains('airport') || t.contains('机场') || lower.contains('аэропорт');
    return search(hasWord || t.isEmpty ? t : '$t airport');
  }

  Place placeFromCandidate(PlaceCandidate c, PlaceCategory category) => Place(
        id: _uuid.v4(),
        name: c.name,
        address: c.address,
        lat: c.lat,
        lng: c.lng,
        category: category,
      );

  /// Kısa linkler açılır; koordinat sistemi tahminse arayüz sorar ve
  /// cevaba göre [placeFromParsed] çağrılır.
  Future<ParsedLocation?> parseInput(String text) async {
    var input = text;
    final url = LocationParser.extractUrl(text);
    if (url != null && LocationParser.isShortLink(url)) {
      try {
        input = await LinkResolver.resolve(url);
      } catch (_) {
        // açılamadı; orijinal metinle devam
      }
    }
    return LocationParser.parse(input);
  }

  /// Ad bilinmiyorsa boş bırakılır.
  Future<Place?> placeFromParsed(ParsedLocation loc) async {
    final p = loc.toGcj02();
    if (p == null) return null;
    return Place(id: _uuid.v4(), name: loc.label ?? '', lat: p.lat, lng: p.lng);
  }

  /// Haritada basılı tutulan noktadan yer (GCJ-02).
  Place placeFromMap(LatLng gcj) => Place(
        id: _uuid.v4(),
        name: '${gcj.$1.toStringAsFixed(5)}, ${gcj.$2.toStringAsFixed(5)}',
        lat: gcj.$1,
        lng: gcj.$2,
      );

  // --- Plan ---

  String _signature() => [
        for (final p in places) '${p.id}:${p.lat}:${p.lng}:${p.visitMinutes}:${p.visited}',
        settings.toJson().toString(),
      ].join('|');

  Future<void> planRoute() async {
    if (planning) return;
    if (places.isEmpty) {
      lastError = AppError.noPlaces;
      notifyListeners();
      return;
    }
    final manual = trip.manualStart;
    // Başlangıç olarak seçilen yer durak olarak tekrar gelmez.
    final remaining =
        places.where((p) => !p.visited && (p.lat, p.lng) != manual).toList();
    if (remaining.isEmpty) {
      lastError = AppError.allVisited;
      notifyListeners();
      return;
    }
    planning = true;
    lastError = null;
    notifyListeners();
    final sig = _signature();
    try {
      // İzin sorusu cevapsız kalırsa sonsuza kadar bekleme.
      final start = manual ?? await _location.current().timeout(_locationTimeout, onTimeout: () => null);
      final result = await RoutePlanner(client: _router, cache: _cache).plan(remaining, start, settings,
          fallbackStart: trip.arrival,
          firstId: firstDestination?.id,
          // elle seçilen başlangıç her zaman kullanılır
          inChina: manual != null ? (_) => true : _inChina,
          stages: trip.stages,
          startDate: trip.startDate,
          endDate: trip.endDate);
      if (_signature() == sig) {
        plan = result;
        await _storage.savePlan(result);
      }
    } catch (e) {
      lastError = _errorFor(e);
    } finally {
      planning = false;
      notifyListeners();
    }
  }

  /// Telefonun konumunu alır ve [myLocation]'a yazar; alınamazsa null (eski konum kalır).
  Future<LatLng?> locateMe() async {
    final p = await _location.current().timeout(_locationTimeout, onTimeout: () => null);
    if (p != null) {
      myLocation = p;
      notifyListeners();
    }
    return p;
  }

  /// [province] eyaletindeki kayıtlı yerler. Yerler GCJ-02, sınırlar WGS-84: çevrilip bakılır.
  List<Place> placesInProvince(String province) {
    final r = regions;
    if (r == null) return const [];
    return [
      for (final p in places)
        if (r.provinceAt(_wgs((p.lat, p.lng))) == province) p,
    ];
  }

  static LatLng _wgs(LatLng gcj) {
    final w = CoordTransform.gcj02ToWgs84(gcj.$1, gcj.$2);
    return (w.lat, w.lng);
  }

  /// Gerçek dış sınırla (yüklendiyse); yoksa kaba dikdörtgen.
  bool _inChina(LatLng gcj) {
    final r = regions;
    if (r == null) return !CoordTransform.outOfChina(gcj.$1, gcj.$2);
    final w = CoordTransform.gcj02ToWgs84(gcj.$1, gcj.$2);
    return r.contains((w.lat, w.lng));
  }

  AppError _errorFor(Object e) {
    if (e is RouteException) {
      if (e.isQuota) return AppError.quotaExceeded;
      if (e.isKey) return AppError.invalidKey;
      return AppError.other;
    }
    return AppError.network;
  }

  // --- Dış uygulamalar ---

  /// Planı sırayla Google Maps'te açan linkler (9 ara duraktan fazlası parçalara bölünür).
  List<String> dayRouteLinks() {
    final p = plan;
    if (p == null) return const [];
    final stops = [
      for (final d in p.days)
        for (final s in d.stops)
          if (placeById(s.placeId) case final place?) (place.lat, place.lng),
    ];
    return dayRouteUrls(p.start, stops, p.settings.mode);
  }

  Future<void> openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  Future<void> openNavigation(Place p) =>
      launchUrl(Uri.parse(navigationUrl(p, settings.mode)), mode: LaunchMode.externalApplication);
}
