import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/storage.dart';
import 'package:travel_planner/state/procurement_controller.dart';

class FakePhotos implements PhotoService {
  var n = 0;
  final deleted = <String>[];
  @override
  Future<List<String>> pick(PhotoSource source) async => ['/p/logo${n++}.png'];
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

/// Soraglar kütüphanesinin yerine: id → soru / topar.
final templates = <String, QuestionTemplate>{};
final groups = <String, QuestionGroup>{};

QuestionTemplate tpl(String id, String title,
    {AnswerType type = AnswerType.shortText, String? groupId, bool required = false, String unit = ''}) {
  final t = QuestionTemplate(
      id: id,
      title: title,
      type: type,
      groupId: groupId,
      required: required,
      unit: unit,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026));
  templates[id] = t;
  return t;
}

Future<ProcurementController> proc([FakePhotos? photos]) async {
  final c = ProcurementController(
      storage: Storage(), photos: photos ?? FakePhotos(), template: (id) => templates[id], group: (id) => groups[id]);
  await c.load();
  return c;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    templates.clear();
    groups.clear();
  });

  test('proje: ad zorunlu, referans numarası sırayla önerilir, alanlar kalıcı', () async {
    final c = await proc();
    expect(await c.createProject(name: '  '), isNull);
    final year = DateTime.now().year;
    expect(c.suggestRefNo(), 'PRJ-$year-001');
    final deadline = DateTime(year + 1, 3, 1);
    final p = (await c.createProject(
        name: 'Futbol örtgisi zawody', description: 'Emeli ot', refNo: c.suggestRefNo(), deadline: deadline))!;
    expect((p.status, p.refNo), (ProjectStatus.draft, 'PRJ-$year-001'));
    expect(c.suggestRefNo(), 'PRJ-$year-002');
    await c.createProject(name: 'Oba hojalyk enjamlary');

    final again = await proc();
    expect(again.projects.map((x) => x.name), ['Oba hojalyk enjamlary', 'Futbol örtgisi zawody']);
    final saved = again.projectById(p.id)!;
    expect((saved.description, saved.deadline, saved.refNo), ('Emeli ot', deadline, 'PRJ-$year-001'));
  });

  test('proje düzenlenir, durumu değişir; arşivlenen eski durumuna açılır', () async {
    final c = await proc();
    final p = (await c.createProject(name: 'A'))!;
    await c.updateProject(p.id, name: 'B', description: 'd', refNo: 'R-1', deadline: () => DateTime(2027));
    await c.setProjectStatus(p.id, ProjectStatus.evaluation);
    var x = c.projectById(p.id)!;
    expect((x.name, x.description, x.refNo, x.deadline, x.status),
        ('B', 'd', 'R-1', DateTime(2027), ProjectStatus.evaluation));
    await c.updateProject(p.id, deadline: () => null);
    expect(c.projectById(p.id)!.deadline, isNull);

    await c.setProjectStatus(p.id, ProjectStatus.archived);
    expect(c.activeProjects, isEmpty);
    expect(c.archivedProjects.single.id, p.id);
    await c.reopenProject(p.id);
    x = c.projectById(p.id)!;
    expect(x.status, ProjectStatus.evaluation);
    expect(c.activeProjects.single.id, p.id);
  });

  test('şirket profili kaydedilir; logo değişince eski logo dosyası silinir', () async {
    final photos = FakePhotos();
    final c = await proc(photos);
    expect(c.company.isEmpty, isTrue);
    await c.updateCompany(c.company.copyWith(name: 'Zaxo HJ', website: 'zaxo.tm', phone: '+993'));
    await c.pickLogo();
    await c.pickLogo();
    expect(c.company.logoPath, '/p/logo1.png');
    expect(photos.deleted, ['/p/logo0.png']);
    await c.removeLogo();
    expect(c.company.logoPath, isNull);
    expect(photos.deleted, ['/p/logo0.png', '/p/logo1.png']);

    final again = await proc();
    expect((again.company.name, again.company.website, again.company.phone), ('Zaxo HJ', 'zaxo.tm', '+993'));
  });

  test('bozuk kayıt yedeklenir, modül boş açılır', () async {
    SharedPreferences.setMockInitialValues({'proc_v1': '{bozuk'});
    final c = await proc();
    expect(c.projects, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('proc_v1_corrupt'), '{bozuk');
  });

  test('hatlar: proje içinde oluşturulur, düzenlenir, arşivlenir, silinir; alanlar kalıcı', () async {
    final c = await proc();
    final p = (await c.createProject(name: 'Zawod'))!;
    expect(await c.createLine(projectId: p.id, name: ' '), isNull);
    expect(await c.createLine(projectId: 'yok', name: 'Hat'), isNull);
    final a = (await c.createLine(
        projectId: p.id,
        name: 'Ýüplik liniýasy',
        description: 'PP ýüplik',
        requirements: '6 m ini',
        capacity: '500 t/aý',
        budget: 1200000,
        currency: 'usd'))!;
    final b = (await c.createLine(projectId: p.id, name: 'Tafting'))!;
    expect(c.lines(p.id).map((x) => x.name), ['Ýüplik liniýasy', 'Tafting']);

    await c.updateLine(b.id, name: 'Tafting liniýasy', budget: () => 300000, currency: 'CNY');
    await c.updateLine(b.id, name: '  ');
    expect(c.lineById(b.id)!.name, 'Tafting liniýasy');

    await c.setLineArchived(a.id, true);
    expect(c.lines(p.id).map((x) => x.id), [b.id]);
    expect(c.archivedLines(p.id).map((x) => x.id), [a.id]);

    final again = await proc();
    final x = again.lineById(a.id)!;
    expect((x.projectId, x.description, x.requirements, x.capacity, x.budget, x.currency, x.archived),
        (p.id, 'PP ýüplik', '6 m ini', '500 t/aý', 1200000.0, 'USD', true));
    expect((again.lineById(b.id)!.budget, again.lineById(b.id)!.currency), (300000.0, 'CNY'));

    await again.setLineArchived(a.id, false);
    await again.deleteLine(b.id);
    expect(again.lines(p.id).map((x) => x.id), [a.id]);
  });

  test('tedarikçi kaydı: ad zorunlu, ayrıntılar kalıcı, ada göre sıralı, arşiv', () async {
    final c = await proc();
    expect(await c.createSupplier(const SupplierDetails(name: '  ')), isNull);
    final s = (await c.createSupplier(const SupplierDetails(
        name: 'Zhejiang Tuft',
        nameZh: '浙江簇绒',
        nameEn: 'Zhejiang Tuft Co.',
        address: 'Hangzhou, Xihu',
        addressZh: '杭州西湖',
        addressEn: 'Xihu, Hangzhou',
        country: 'China',
        city: 'Hangzhou',
        website: 'tuft.cn',
        email: 'a@tuft.cn',
        phone: '+86',
        contactPerson: 'Li Wei',
        contactPosition: 'Satyş',
        notes: 'Gowy',
        placeId: 'pl1')))!;
    await c.createSupplier(const SupplierDetails(name: 'Anhui Yarn'));
    expect(c.suppliers.map((x) => x.details.name), ['Anhui Yarn', 'Zhejiang Tuft']);

    await c.updateSupplier(s.id, s.details.copyWith(city: 'Ningbo', placeId: () => null));
    await c.updateSupplier(s.id, s.details.copyWith(name: ' '));
    await c.setSupplierArchived(s.id, true);
    expect(c.suppliers.map((x) => x.details.name), ['Anhui Yarn']);
    expect(c.archivedSuppliers.single.id, s.id);

    final again = await proc();
    final d = again.supplierById(s.id)!.details;
    expect((d.name, d.nameZh, d.addressEn, d.city, d.contactPerson, d.contactPosition, d.notes, d.placeId),
        ('Zhejiang Tuft', '浙江簇绒', 'Xihu, Hangzhou', 'Ningbo', 'Li Wei', 'Satyş', 'Gowy', null));
    expect(again.supplierById(s.id)!.archived, isTrue);
  });

  test('bir firma aynı projede yalnız bir hatta; başka projede serbest; kopya oluşmaz', () async {
    final c = await proc();
    final p1 = (await c.createProject(name: 'P1'))!;
    final p2 = (await c.createProject(name: 'P2'))!;
    final l1 = (await c.createLine(projectId: p1.id, name: 'Hat 1'))!;
    final l2 = (await c.createLine(projectId: p1.id, name: 'Hat 2'))!;
    final l3 = (await c.createLine(projectId: p2.id, name: 'Hat 3'))!;
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;

    expect(await c.addCandidate(l1.id, a.id), CandidateResult.added);
    expect(await c.addCandidate(l1.id, a.id), CandidateResult.alreadyInLine);
    expect(await c.addCandidate(l2.id, a.id), CandidateResult.inOtherLine);
    expect(c.lineOfSupplier(p1.id, a.id)!.id, l1.id);
    expect(await c.addCandidate(l3.id, a.id), CandidateResult.added);
    expect(await c.addCandidate(l2.id, b.id), CandidateResult.added);
    expect(c.suppliers.length, 2);
    expect(c.candidates(l1.id).map((s) => s.id), [a.id]);
    expect(c.candidates(l2.id).map((s) => s.id), [b.id]);

    // arşivdeki hat da firmayı tutar
    await c.setLineArchived(l1.id, true);
    expect(await c.addCandidate(l2.id, a.id), CandidateResult.inOtherLine);
    await c.setLineArchived(l1.id, false);

    await c.removeCandidate(l1.id, a.id);
    expect(await c.addCandidate(l2.id, a.id), CandidateResult.added);
    expect(c.supplierUsage(a.id).map((u) => (u.project.id, u.line.id)), [(p1.id, l2.id), (p2.id, l3.id)]);

    final again = await proc();
    expect(again.candidates(l2.id).map((s) => s.id), [b.id, a.id]);
  });

  test('kilitli proje (tamamlandy ya da arhiw): adaylar değişmez', () async {
    final c = await proc();
    final p = (await c.createProject(name: 'P'))!;
    final l = (await c.createLine(projectId: p.id, name: 'Hat'))!;
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    await c.addCandidate(l.id, a.id);
    for (final s in [ProjectStatus.completed, ProjectStatus.archived]) {
      await c.setProjectStatus(p.id, s);
      expect(c.isProjectLocked(p.id), isTrue);
      expect(await c.addCandidate(l.id, b.id), CandidateResult.locked);
      expect(await c.removeCandidate(l.id, a.id), isFalse);
      expect(c.candidates(l.id).map((s) => s.id), [a.id]);
      await c.reopenProject(p.id);
      await c.setProjectStatus(p.id, ProjectStatus.evaluation);
    }
    expect(c.isProjectLocked(p.id), isFalse);
    expect(await c.removeCandidate(l.id, a.id), isTrue);
  });

  test('hatta kullanılan firma silinemez (arşivlenir); hat silinince firma kaydı kalır', () async {
    final c = await proc();
    final p = (await c.createProject(name: 'P'))!;
    final l = (await c.createLine(projectId: p.id, name: 'Hat'))!;
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    await c.addCandidate(l.id, a.id);
    expect(await c.deleteSupplier(a.id), isFalse);
    expect(c.supplierById(a.id), isNotNull);
    expect(await c.deleteSupplier(b.id), isTrue);
    expect(c.supplierById(b.id), isNull);

    await c.deleteLine(l.id);
    expect(c.lineById(l.id), isNull);
    expect(c.supplierById(a.id), isNotNull);
    expect(c.supplierUsage(a.id), isEmpty);
    expect(await c.deleteSupplier(a.id), isTrue);
  });

  Future<(ProcurementController, ProductionLine)> withLine() async {
    final c = await proc();
    final p = (await c.createProject(name: 'P'))!;
    final l = (await c.createLine(projectId: p.id, name: 'Hat'))!;
    return (c, l);
  }

  test('soru formu: kütüphaneden eklenir (tekrar eklenmez), sıralanır, zorunlu işaretlenir, çıkarılır', () async {
    final (c, l) = await withLine();
    groups['g1'] = QuestionGroup(id: 'g1', name: 'Önümçilik', createdAt: DateTime(2026), updatedAt: DateTime(2026));
    tpl('a', 'Kuwwaty', type: AnswerType.number, groupId: 'g1', unit: 't/aý');
    tpl('b', 'Kepillik', required: true);
    tpl('c', 'Eltip bermek');
    expect(c.formDraft(l.id), isNull);
    await c.addToForm(l.id, ['a', 'b', 'a', 'yok']);
    await c.addToForm(l.id, ['b', 'c']);
    var d = c.formDraft(l.id)!;
    expect(d.map((q) => q.sourceId), ['a', 'b', 'c']);
    expect((d[0].title, d[0].unit, d[0].groupName, d[0].type), ('Kuwwaty', 't/aý', 'Önümçilik', AnswerType.number));
    expect(d.map((q) => q.required), [false, true, false]);

    await c.reorderForm(l.id, ['c', 'a', 'b']);
    await c.setFormRequired(l.id, 'a', true);
    await c.removeFromForm(l.id, 'b');
    d = c.formDraft(l.id)!;
    expect(d.map((q) => (q.sourceId, q.required)), [('c', false), ('a', true)]);

    // garalama kütüphanedäki täze teksti görkezýär
    tpl('a', 'Kuwwaty (aýda)', type: AnswerType.number, groupId: 'g1', unit: 't/aý');
    expect(c.formDraft(l.id)![1].title, 'Kuwwaty (aýda)');

    final again = await proc();
    expect(again.formDraft(l.id)!.map((q) => q.sourceId), ['c', 'a']);
  });

  test('yayımlanan sürüm donar; sonraki değişiklik yeni sürüm açar, soru kimlikleri korunur', () async {
    final (c, l) = await withLine();
    tpl('a', 'A');
    tpl('b', 'B');
    expect(await c.publishForm(l.id), isNull); // boş garalama
    await c.addToForm(l.id, ['a', 'b']);
    final v1 = (await c.publishForm(l.id))!;
    expect(v1.no, 1);
    expect(v1.questions.map((q) => q.title), ['A', 'B']);
    expect(c.formDraft(l.id), isNull);
    expect(c.currentVersion(l.id)!.no, 1);

    // kütüphane üýtgese-de çap edilen wersiýa üýtgemeýär
    tpl('a', 'A täze');
    expect(c.currentVersion(l.id)!.questions.first.title, 'A');

    // üýtgetmek täze garalama açýar
    tpl('c', 'C');
    await c.addToForm(l.id, ['c']);
    expect(c.formDraft(l.id)!.map((q) => q.title), ['A täze', 'B', 'C']);
    expect(c.currentVersion(l.id)!.no, 1);
    final v2 = (await c.publishForm(l.id))!;
    expect(v2.no, 2);
    expect(v2.questions[0].id, v1.questions[0].id); // şol bir sorag → şol bir id
    expect(v2.questions[1].id, v1.questions[1].id);
    expect(v2.questions[2].id, isNot(anyOf(v1.questions[0].id, v1.questions[1].id)));
    expect(c.versions(l.id).map((v) => v.no), [1, 2]);

    // garalamany ýatyrmak: çap edilen galýar
    await c.removeFromForm(l.id, 'a');
    expect(c.formDraft(l.id)!.length, 2);
    await c.discardDraft(l.id);
    expect(c.formDraft(l.id), isNull);
    expect(c.currentVersion(l.id)!.questions.length, 3);

    final again = await proc();
    expect(again.versions(l.id).map((v) => (v.no, v.questions.length)), [(1, 2), (2, 3)]);
    expect(again.versionByNo(l.id, 1)!.questions.first.title, 'A');
  });

  test('kütüphaneden silinen soru yayımlanmış kopyadan taşınır', () async {
    final (c, l) = await withLine();
    tpl('a', 'A');
    tpl('b', 'B');
    await c.addToForm(l.id, ['a', 'b']);
    await c.publishForm(l.id);
    templates.remove('a');
    await c.setFormRequired(l.id, 'b', true);
    expect(c.formDraft(l.id)!.map((q) => q.title), ['A', 'B']);
    final v2 = (await c.publishForm(l.id))!;
    expect(v2.questions.map((q) => (q.title, q.required)), [('A', false), ('B', true)]);
  });

  test('firmaya özel ek sorular: ayrı liste, aynı soru iki kez yok, çıkarılır', () async {
    final (c, l) = await withLine();
    final s = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.addCandidate(l.id, s.id);
    tpl('x', 'Goşmaça');
    tpl('y', 'Ýene');
    await c.addExtras(l.id, s.id, ['x', 'x', 'y']);
    expect(c.extras(l.id, s.id).map((q) => q.title), ['Goşmaça', 'Ýene']);
    expect(c.formDraft(l.id), isNull); // umumy forma girmeýär
    await c.removeExtra(l.id, s.id, c.extras(l.id, s.id).first.id);
    final again = await proc();
    expect(again.extras(l.id, s.id).map((q) => q.title), ['Ýene']);
  });

  test('kilitli projede ya da arşivdeki hatta form değişmez; hat silinince formu da silinir', () async {
    final (c, l) = await withLine();
    tpl('a', 'A');
    await c.setLineArchived(l.id, true);
    expect(await c.addToForm(l.id, ['a']), isFalse);
    await c.setLineArchived(l.id, false);
    expect(await c.addToForm(l.id, ['a']), isTrue);
    await c.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(await c.publishForm(l.id), isNull);
    expect(await c.removeFromForm(l.id, 'a'), isFalse);
    await c.setProjectStatus(l.projectId, ProjectStatus.evaluation);
    await c.publishForm(l.id);
    await c.deleteLine(l.id);
    expect(c.versions(l.id), isEmpty);
    final again = await proc();
    expect(again.versions(l.id), isEmpty);
  });

  test('Word gönderimi: son yayımlanan sürümle kaydedilir; gönderilen firmanın ek sorusu silinmez', () async {
    final (c, l) = await withLine();
    final s = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.addCandidate(l.id, s.id);
    tpl('a', 'A');
    tpl('x', 'X');
    expect(await c.recordIssue(l.id, s.id, documentId: 'd0'), isNull); // wersiýa ýok
    await c.addToForm(l.id, ['a']);
    await c.publishForm(l.id);
    await c.addExtras(l.id, s.id, ['x']);
    final i1 = (await c.recordIssue(l.id, s.id, documentId: 'd1'))!;
    expect((i1.versionNo, i1.documentId, i1.supplierId), (1, 'd1', s.id));
    final xid = c.extras(l.id, s.id).single.id;
    expect(await c.removeExtra(l.id, s.id, xid), isFalse);
    expect(c.extras(l.id, s.id), isNotEmpty);

    await c.addToForm(l.id, ['x']);
    await c.publishForm(l.id);
    final i2 = (await c.recordIssue(l.id, s.id, documentId: 'd2'))!;
    expect(i2.versionNo, 2);
    expect(c.issues(l.id, s.id).map((i) => i.versionNo), [1, 2]);
    expect(c.lastIssue(l.id, s.id)!.id, i2.id);

    final again = await proc();
    expect(again.issues(l.id, s.id).map((i) => (i.versionNo, i.documentId)), [(1, 'd1'), (2, 'd2')]);
  });

  test('cevaplar: hat + firma + sürüm başına ayrı kayıt; birleştirilir; ekler ve belge korunur', () async {
    final (c, l) = await withLine();
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    await c.addCandidate(l.id, a.id);
    await c.addCandidate(l.id, b.id);
    expect(c.answers(l.id, a.id, 1), isEmpty);
    expect(await c.applyAnswers(l.id, a.id, 1, {'q1': const QuestionAnswer(value: TextValue('x'))}, documentId: 'd1'),
        isTrue);
    await c.applyAnswers(l.id, a.id, 1, {'q2': const QuestionAnswer(value: TextValue('y'), note: 'n')});
    // öňki jogabyň goşundylary we belligi täze baha bilen saklanýar
    await c.applyAnswers(l.id, a.id, 1, {
      'q2': const QuestionAnswer(value: TextValue('z')),
    });
    expect(c.answers(l.id, a.id, 1).keys, {'q1', 'q2'});
    expect((c.answers(l.id, a.id, 1)['q2']!.value, c.answers(l.id, a.id, 1)['q2']!.note), (const TextValue('z'), 'n'));
    expect(c.answers(l.id, b.id, 1), isEmpty); // A-nyň jogaby B-ä geçmeýär
    expect(c.answers(l.id, a.id, 2), isEmpty);
    expect(c.submissionOf(l.id, a.id, 1)!.documentIds, ['d1']);
    expect(c.answerVersions(l.id, a.id), [1]);

    final again = await proc();
    expect(again.answers(l.id, a.id, 1)['q1']!.value, const TextValue('x'));
  });

  test('cevabı olan firma hattan çıkarılmaz, cevabı olan hat silinmez; kilitli projede cevap yazılmaz', () async {
    final (c, l) = await withLine();
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.addCandidate(l.id, a.id);
    await c.applyAnswers(l.id, a.id, 1, {'q1': const QuestionAnswer(value: TextValue('x'))});
    expect(c.hasAnswers(l.id, a.id), isTrue);
    expect(await c.removeCandidate(l.id, a.id), isFalse);
    expect(c.candidates(l.id).single.id, a.id);
    expect(await c.deleteLine(l.id), isFalse);
    expect(c.lineById(l.id), isNotNull);
    await c.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(await c.applyAnswers(l.id, a.id, 1, {'q2': const QuestionAnswer(value: TextValue('y'))}), isFalse);
  });

  test('elle cevap: değer, degişli däl ve not ayrı ayrı; not silinebilir; kilitli projede yazılmaz', () async {
    final (c, l) = await withLine();
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.addCandidate(l.id, a.id);
    expect(await c.setAnswerValue(l.id, a.id, 1, 'q1', const NumberValue(5, 't')), isTrue);
    await c.setAnswerNote(l.id, a.id, 1, 'q1', 'bellik');
    await c.setAnswerNa(l.id, a.id, 1, 'q2', true);
    var ans = c.answers(l.id, a.id, 1);
    expect((ans['q1']!.value, ans['q1']!.note, ans['q2']!.notApplicable), (const NumberValue(5, 't'), 'bellik', true));
    await c.setAnswerNote(l.id, a.id, 1, 'q1', '');
    await c.setAnswerValue(l.id, a.id, 1, 'q1', null);
    ans = c.answers(l.id, a.id, 1);
    expect((ans['q1']!.value, ans['q1']!.note), (null, ''));
    await c.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(await c.setAnswerValue(l.id, a.id, 1, 'q1', const TextValue('x')), isFalse);
  });

  test('teklif: tutarlar kendi para birimiyle; toplam elle ya da aynı para birimindeki kalemlerden', () {
    final now = DateTime(2026);
    Quotation q(Money? total, Map<QuoteItemKind, Money> items) =>
        Quotation(id: 'x', lineId: 'l', supplierId: 's', createdAt: now, updatedAt: now, total: total, items: items);
    expect(q(const Money(100, 'USD'), {QuoteItemKind.equipment: const Money(90, 'USD')}).totalPrice,
        const Money(100, 'USD'));
    expect(
        q(null, {QuoteItemKind.equipment: const Money(90, 'USD'), QuoteItemKind.transport: const Money(10, 'USD')})
            .totalPrice,
        const Money(100, 'USD'));
    // dürli pul birlikleri goşulmaýar
    expect(
        q(null, {QuoteItemKind.equipment: const Money(90, 'USD'), QuoteItemKind.transport: const Money(10, 'CNY')})
            .totalPrice,
        isNull);
    expect(q(null, const {}).totalPrice, isNull);
  });

  test('teklifler: oluşturulur, düzenlenir, silinir, kalıcı; teklifi olan firma hattan çıkarılmaz', () async {
    final (c, l) = await withLine();
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.addCandidate(l.id, a.id);
    final q1 = (await c.saveQuote(QuoteDraft(
      lineId: l.id,
      supplierId: a.id,
      number: 'Q-17',
      date: DateTime(2026, 3, 1),
      validUntil: DateTime(2026, 6, 1),
      total: const Money(1200000, 'usd'),
      items: {QuoteItemKind.equipment: const Money(1000000, 'usd'), QuoteItemKind.transport: const Money(80000, 'cny')},
      payment: '30% öňünden',
      delivery: '120 gün',
      warranty: '24 aý',
      notes: 'FOB Shanghai',
      documentIds: ['doc1'],
    )))!;
    expect((q1.total, q1.items[QuoteItemKind.transport]), (const Money(1200000, 'USD'), const Money(80000, 'CNY')));
    final q2 =
        (await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: a.id, number: 'Q-18', date: DateTime(2026, 4, 1))))!;
    expect(c.quotes(l.id, a.id).map((q) => q.number), ['Q-18', 'Q-17']); // täzesi öňde
    expect(await c.removeCandidate(l.id, a.id), isFalse);
    expect(await c.deleteLine(l.id), isFalse);

    await c.saveQuote(QuoteDraft.from(q1).copyWith(number: 'Q-17b', total: () => null));
    expect((c.quoteById(q1.id)!.number, c.quoteById(q1.id)!.total), ('Q-17b', null));
    await c.deleteQuote(q2.id);
    final again = await proc();
    final x = again.quotes(l.id, a.id).single;
    expect((x.number, x.payment, x.delivery, x.warranty, x.notes, x.validUntil),
        ('Q-17b', '30% öňünden', '120 gün', '24 aý', 'FOB Shanghai', DateTime(2026, 6, 1)));
    expect(x.documentIds, ['doc1']);
    await again.setProjectStatus(l.projectId, ProjectStatus.archived);
    expect(await again.saveQuote(QuoteDraft(lineId: l.id, supplierId: a.id, number: 'Q-19')), isNull);
  });

  test('proje para birimi we kurlar: büyük harf, oňyn kurlar, kalıcı; kilitli projede üýtgemez', () async {
    final (c, l) = await withLine();
    expect(await c.setProjectCurrency(l.projectId, ' usd ', {'cny': 0.14, 'eur': 0, 'USD': 2, ' rub ': 0.011}), isTrue);
    final again = await proc();
    final p = again.projectById(l.projectId)!;
    expect(p.compareCurrency, 'USD');
    expect(p.rates, {'CNY': 0.14, 'RUB': 0.011});
    await again.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(await again.setProjectCurrency(l.projectId, 'EUR', const {}), isFalse);
  });

  test('deňeşdirmek: her firma öz jogap beren wersiýasy bilen; bahalar esasy pul birliginde', () async {
    final (c, l) = await withLine();
    tpl('t1', 'Kuwwaty', type: AnswerType.number, unit: 't');
    tpl('t2', 'Kepillik');
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    await c.addCandidate(l.id, a.id);
    await c.addCandidate(l.id, b.id);
    await c.addToForm(l.id, ['t1']);
    await c.publishForm(l.id);
    final q1 = c.currentVersion(l.id)!.questions.single;
    await c.setAnswerValue(l.id, a.id, 1, q1.id, const NumberValue(500, 't'));
    await c.addToForm(l.id, ['t2']);
    await c.publishForm(l.id);
    final q2 = c.currentVersion(l.id)!.questions.firstWhere((q) => q.sourceId == 't2');
    await c.setAnswerValue(l.id, b.id, 2, q1.id, const NumberValue(700, 't'));
    expect((c.compareVersion(l.id, a.id)!.no, c.compareVersion(l.id, b.id)!.no), (1, 2));
    final cmp = c.comparison(l.id);
    expect(cmp.mixedVersions, isTrue);
    expect(cmp.common.single.numbers, {a.id: 500.0, b.id: 700.0});
    expect(cmp.partial.single.q.id, q2.id);

    await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: a.id, total: const Money(100, 'USD')));
    await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: b.id, total: const Money(1000, 'CNY')));
    expect(c.comparedPrices(l.id), {a.id: null, b.id: null}); // kurs ýok: deňeşdirilmeýär
    await c.setProjectCurrency(l.projectId, 'USD', {'CNY': 0.14});
    expect(c.comparedPrices(l.id)[b.id]!.amount, closeTo(140, 1e-9));
  });

  test('baha bermek: ölçütler, ölçek, ballar, teklip edilýän ballar; kalıcı; kilitli projede üýtgemez', () async {
    final (c, l) = await withLine();
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    await c.addCandidate(l.id, a.id);
    await c.addCandidate(l.id, b.id);
    expect(await c.addCriterion(l.id, name: ' '), isNull);
    expect(await c.addCriterion(l.id, name: 'X', weight: -1), isNull);
    final price =
        (await c.addCriterion(l.id, name: ' Baha ', weight: 60, direction: ScoreDirection.lower, linkPrice: true))!;
    final quality = (await c.addCriterion(l.id, name: 'Hil', weight: 40))!;
    expect(c.evaluation(l.id).criteria.map((x) => x.name), ['Baha', 'Hil']);

    await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: a.id, total: const Money(100, 'USD')));
    await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: b.id, total: const Money(200, 'USD')));
    expect(c.criterionValues(l.id, price), {a.id: 100.0, b.id: 200.0});
    expect(await c.applySuggestions(l.id, price.id), 2);
    expect(c.evaluation(l.id).scores[price.id], {a.id: const Score(5), b.id: const Score(1)});

    expect(await c.setScore(l.id, quality.id, a.id, 6), isFalse); // ölçekden daşary
    expect(await c.setScore(l.id, quality.id, a.id, 4, note: ' gowy material '), isTrue);
    var r = c.evaluationResult(l.id);
    expect((r.complete, r.totals[a.id], r.totals[b.id], r.missing[b.id]), (false, 92.0, null, 1));
    expect(await c.setScale(l.id, 10), isFalse); // ballar bar
    await c.setScore(l.id, quality.id, b.id, 3);
    r = c.evaluationResult(l.id);
    expect(r.complete, isTrue);
    expect(r.ranking, [a.id, b.id]);

    await c.updateCriterion(l.id, quality.copyWith(weight: 30));
    expect(c.evaluationResult(l.id).weightsOk, isFalse);
    await c.setScore(l.id, quality.id, b.id, null);
    expect(c.evaluation(l.id).scores[quality.id]!.containsKey(b.id), isFalse);
    await c.removeCriterion(l.id, quality.id);
    expect(c.evaluation(l.id).scores.containsKey(quality.id), isFalse);

    final again = await proc();
    final e = again.evaluation(l.id);
    expect((e.criteria.single.name, e.criteria.single.direction, e.criteria.single.linkPrice),
        ('Baha', ScoreDirection.lower, true));
    expect(e.scores[price.id]![a.id], const Score(5));
    await again.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(await again.setScore(l.id, price.id, a.id, 3), isFalse);
    expect(await again.addCriterion(l.id, name: 'Z'), isNull);
  });

  test('ölçek: ballar ýok bolsa 5 ýa-da 10', () async {
    final (c, l) = await withLine();
    expect(await c.setScale(l.id, 7), isFalse);
    expect(await c.setScale(l.id, 10), isTrue);
    expect(c.evaluation(l.id).scale, 10);
  });

  test('karar: tek kazanan, anlık görüntü (sürüm, puan, fiyat), kalıcı; kaybedenler ve teklifleri silinmez', () async {
    final (c, l) = await withLine();
    tpl('t1', 'Kuwwaty', type: AnswerType.number, unit: 't');
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    final x = (await c.createSupplier(const SupplierDetails(name: 'X')))!;
    await c.addCandidate(l.id, a.id);
    await c.addCandidate(l.id, b.id);
    await c.addToForm(l.id, ['t1']);
    await c.publishForm(l.id);
    final cr = (await c.addCriterion(l.id, name: 'Hil', weight: 100))!;
    await c.setScore(l.id, cr.id, a.id, 4);
    await c.setScore(l.id, cr.id, b.id, 2);
    final qb = (await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: b.id, total: const Money(90, 'USD'))))!;
    await c.saveQuote(QuoteDraft(lineId: l.id, supplierId: a.id, total: const Money(100, 'USD')));

    expect(await c.decide(l.id, x.id), isNull); // aday däl
    final d = (await c.decide(l.id, a.id, strengths: ' kuwwat ', weaknesses: 'gymmat', notes: 'iň gowy hil'))!;
    expect(
        (d.supplierId, d.versionNo, d.score, d.scoreComplete, d.price), (a.id, 1, 80.0, true, const Money(100, 'USD')));
    expect((d.strengths, d.weaknesses, d.notes), ('kuwwat', 'gymmat', 'iň gowy hil'));
    expect(d.totals, {a.id: 80.0, b.id: 40.0});
    expect(await c.decide(l.id, b.id), isNull); // ikinji ýeňiji ýok
    expect(c.decisionOf(l.id)!.id, d.id);

    expect(await c.removeCandidate(l.id, b.id), isFalse);
    expect(await c.deleteQuote(qb.id), isFalse);
    expect(await c.deleteLine(l.id), isFalse);

    final again = await proc();
    expect(again.decisionOf(l.id)!.supplierId, a.id);
  });

  test('karar täzeden açylýar: düşündiriş hökmany, köne karar taryhda galýar; ýapyk taslamada karar ýok', () async {
    final (c, l) = await withLine();
    final a = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    final b = (await c.createSupplier(const SupplierDetails(name: 'B')))!;
    await c.addCandidate(l.id, a.id);
    await c.addCandidate(l.id, b.id);
    final d1 = (await c.decide(l.id, a.id))!;
    expect(d1.score, isNull);
    expect(await c.reopenDecision(l.id, '  '), isFalse);
    expect(await c.reopenDecision(l.id, 'täze teklip geldi'), isTrue);
    expect(c.decisionOf(l.id), isNull);
    final d2 = (await c.decide(l.id, b.id))!;
    final h = c.decisionHistory(l.id);
    expect(h.map((d) => d.id), [d2.id, d1.id]);
    expect((h[1].reopenNote, h[1].reopenedAt != null, h[0].reopenedAt), ('täze teklip geldi', true, null));
    expect(await c.reopenDecision(l.id, 'x'), isTrue);
    await c.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(await c.decide(l.id, a.id), isNull);
  });

  AnswerAttachment att(String id, AttachmentKind k, String path) =>
      AnswerAttachment(id: id, kind: k, photoPath: path, size: 10, createdAt: DateTime(2026));

  test('medya: taslama, liniýa, üpjünçi, teklip; düşündiriş; foto aýrylanda faýl pozulýar, wideo galýar; kilit',
      () async {
    final photos = FakePhotos();
    final (_, l) = await withLine();
    final c2 = await proc(photos);
    final s = (await c2.createSupplier(const SupplierDetails(name: 'A')))!;
    await c2.addCandidate(l.id, s.id);
    final q = (await c2.saveQuote(QuoteDraft(lineId: l.id, supplierId: s.id)))!;
    for (final owner in [l.projectId, l.id, s.id, q.id]) {
      expect(await c2.addMedia(owner, [att('p-$owner', AttachmentKind.photo, '/photos/$owner.jpg')]), isTrue);
    }
    expect(await c2.addMedia('nope', [att('z', AttachmentKind.photo, '/z.jpg')]), isFalse);
    await c2.addMedia(l.id, [att('v', AttachmentKind.video, '/videos/v.mp4')]);
    await c2.setMediaCaption(l.id, 'v', ' synag ');
    expect(c2.media(l.id).map((x) => (x.id, x.caption)), [('p-${l.id}', ''), ('v', 'synag')]);
    expect(c2.referencedMedia(), containsAll(['/videos/v.mp4', '/photos/${q.id}.jpg']));

    await c2.removeMedia(l.id, 'v');
    await c2.removeMedia(l.id, 'p-${l.id}');
    expect(photos.deleted, ['/photos/${l.id}.jpg']);
    expect(await c2.deleteQuote(q.id), isTrue);
    expect(c2.media(q.id), isEmpty);
    expect(photos.deleted, contains('/photos/${q.id}.jpg'));

    final again = await proc();
    expect(again.media(s.id).single.photoPath, '/photos/${s.id}.jpg');
    await again.setProjectStatus(l.projectId, ProjectStatus.completed);
    expect(again.mediaEditable(l.projectId), isFalse);
    expect(again.mediaEditable(l.id), isFalse);
    expect(again.mediaEditable(s.id), isTrue); // üpjünçi taslama bagly däl
    expect(await again.addMedia(l.id, [att('w', AttachmentKind.video, '/videos/w.mp4')]), isFalse);
  });

  test('cevap ekleri: foto, wideo, belge; düşündiriş; aýyrmak; ýapyk taslamada üýtgemez', () async {
    final (c, l) = await withLine();
    final s = (await c.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.addCandidate(l.id, s.id);
    final v = att('v', AttachmentKind.video, '/videos/a.mp4');
    final d = AnswerAttachment(id: 'd', kind: AttachmentKind.document, documentId: 'doc1', createdAt: DateTime(2026));
    expect(await c.addAnswerAttachments(l.id, s.id, 1, 'q1', [v, d]), isTrue);
    await c.setAnswerAttachmentCaption(l.id, s.id, 1, 'q1', 'v', 'zawod');
    expect(c.answers(l.id, s.id, 1)['q1']!.attachments.map((x) => (x.id, x.caption)), [('v', 'zawod'), ('d', '')]);
    expect(c.referencedMedia(), {'/videos/a.mp4'});
    await c.removeAnswerAttachment(l.id, s.id, 1, 'q1', 'd');
    expect(c.answers(l.id, s.id, 1)['q1']!.attachments.single.id, 'v');
    await c.setProjectStatus(l.projectId, ProjectStatus.archived);
    expect(await c.addAnswerAttachments(l.id, s.id, 1, 'q1', [d]), isFalse);
  });
}
