import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/question_import.dart';
import 'package:travel_planner/services/storage.dart';
import 'package:travel_planner/state/qa_controller.dart';

class CountingStorage extends Storage {
  int writes = 0;
  @override
  Future<void> saveQa(QaData d) async {
    writes++;
    await super.saveQa(d);
  }
}

class FakePhotos implements PhotoService {
  List<String> next = const ['/photos/1.jpg'];
  final deleted = <String>[];
  @override
  Future<List<String>> pick(PhotoSource source) async => next;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

Future<QaController> qa([FakePhotos? p]) async {
  final c = QaController(storage: Storage(), photos: p ?? FakePhotos());
  await c.load();
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('başlangıçta hiç soru ve grup yok (hazır soru üretilmez)', () async {
    final c = await qa();
    expect(c.libraryQuestions, isEmpty);
    expect(c.groups, isEmpty);
    expect(c.questionsFor('p1'), isEmpty);
  });

  test('soru oluşturulur, kalıcıdır; boş başlık ve az seçenekli seçim reddedilir', () async {
    final c = await qa();
    expect(await c.createTemplate(title: '  ', type: AnswerType.yesNo), isNull);
    expect(await c.createTemplate(title: 'Renk?', type: AnswerType.singleChoice, options: const ['Gyzyl']), isNull);
    final q = await c.createTemplate(
      title: ' MOQ näçe? ',
      type: AnswerType.number,
      tags: const ['baha'],
      priority: QuestionPriority.high,
      required: true,
    );
    expect(q!.title, 'MOQ näçe?');
    final ch =
        await c.createTemplate(title: 'Töleg', type: AnswerType.multiChoice, options: const ['Nagt', ' ', 'Kart']);
    expect(ch!.options.map((o) => o.label), ['Nagt', 'Kart']);
    expect(ch.options.map((o) => o.id).toSet(), hasLength(2));
    final again = await qa();
    expect(again.libraryQuestions.map((t) => t.title), ['MOQ näçe?', 'Töleg']);
    expect(again.libraryQuestions.first.priority, QuestionPriority.high);
  });

  test('sayı sorusunda birim (unit) saklanır; birim yoksa boş, başka türde atılır', () async {
    final c = await qa();
    final t = (await c.createTemplate(title: 'Kuwwaty', type: AnswerType.number, unit: ' t/aý '))!;
    final y = (await c.createTemplate(title: 'Bar my?', type: AnswerType.yesNo, unit: 'kg'))!;
    expect((t.unit, y.unit), ('t/aý', ''));
    await c.updateTemplate(t.copyWith(unit: 'm/min'));
    final again = await qa();
    expect(again.templateById(t.id)!.unit, 'm/min');
    expect(QuestionTemplate.fromJson({'id': 'x', 'title': 'x', 'type': 'number'}).unit, '');
  });

  test('düzenlemede idsiz yeni seçeneğe id verilir, eskilerin idleri kalır', () async {
    final c = await qa();
    final q = (await c.createTemplate(title: 'R', type: AnswerType.singleChoice, options: const ['a', 'b']))!;
    expect(await c.updateTemplate(q.copyWith(options: [...q.options, const ChoiceOption('', 'c')])), isTrue);
    final opts = c.templateById(q.id)!.options;
    expect(opts.take(2).map((o) => o.id), q.options.map((o) => o.id));
    expect(opts.last.id, isNotEmpty);
    expect(opts.map((o) => o.id).toSet(), hasLength(3));
  });

  test('yalnız bu yer için düzenlemede yeni seçeneğe de id verilir', () async {
    final c = await qa();
    final q = (await c.createTemplate(title: 'R', type: AnswerType.singleChoice, options: const ['a', 'b']))!;
    await c.assign('p1', [q.id]);
    final copy = (await c.editForLocationOnly('p1', q.copyWith(options: [...q.options, const ChoiceOption('', 'c')])))!;
    expect(copy.options.map((o) => o.id).where((id) => id.isEmpty), isEmpty);
    expect(copy.options.map((o) => o.label), ['a', 'b', 'c']);
  });

  test('gruplar: oluştur, yeniden adlandır, sil (sorular grupsuz kalır)', () async {
    final c = await qa();
    final g = await c.createGroup('Önümçilik');
    final q = await c.createTemplate(title: 'A', type: AnswerType.yesNo, groupId: g!.id);
    await c.updateGroup(g.id, name: 'Zawod', description: 'd');
    expect(c.groupById(g.id)!.name, 'Zawod');
    await c.deleteGroup(g.id);
    expect(c.groups, isEmpty);
    expect(c.templateById(q!.id)!.groupId, isNull);
  });

  test('kopyala, düzenle, sırala; silmek arşivler ve yer atamalarını kaldırır', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    final b = (await c.createTemplate(title: 'B', type: AnswerType.shortText))!;
    final copy = (await c.duplicateTemplate(a.id))!;
    expect(copy.id, isNot(a.id));
    expect(copy.title, 'A');
    await c.updateTemplate(b.copyWith(title: 'B2'));
    await c.reorderTemplates([b.id, copy.id, a.id]);
    expect(c.libraryQuestions.map((t) => t.title), ['B2', 'A', 'A']);
    await c.assign('p1', [a.id]);
    await c.archiveTemplate(a.id);
    expect(c.libraryQuestions.map((t) => t.id), isNot(contains(a.id)));
    expect(c.templateById(a.id)!.active, isFalse); // eski ziyaretler için duruyor
    expect(c.questionsFor('p1'), isEmpty);
  });

  test('yere atama: çift atanmaz, sıralanır, kaldırılır; hangi yerlerde kullanıldığı', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    final b = (await c.createTemplate(title: 'B', type: AnswerType.yesNo))!;
    await c.assign('p1', [a.id, b.id, a.id]);
    await c.assign('p2', [a.id]);
    expect(c.questionsFor('p1').map((t) => t.title), ['A', 'B']);
    await c.reorderLocation('p1', [b.id, a.id]);
    expect(c.questionsFor('p1').map((t) => t.title), ['B', 'A']);
    expect(c.locationsUsing(a.id), unorderedEquals(['p1', 'p2']));
    await c.unassign('p1', a.id);
    expect(c.questionsFor('p1').map((t) => t.title), ['B']);
    expect(c.templateById(a.id), isNotNull); // kütüphanede kalır
  });

  test('yalnızca bu yere özel soru kütüphanede görünmez; «yalnız bu yer için düzenle» kopyalar', () async {
    final c = await qa();
    final only = (await c.createTemplate(title: 'Diňe şu ýer', type: AnswerType.yesNo, locationOnly: 'p1'))!;
    expect(c.libraryQuestions, isEmpty);
    expect(c.questionsFor('p1').single.id, only.id);

    final shared = (await c.createTemplate(title: 'Umumy', type: AnswerType.yesNo))!;
    await c.assign('p1', [shared.id]);
    await c.assign('p2', [shared.id]);
    await c.editForLocationOnly('p1', shared.copyWith(title: 'Üýtgedilen'));
    expect(c.questionsFor('p1').map((t) => t.title), ['Diňe şu ýer', 'Üýtgedilen']);
    expect(c.questionsFor('p2').single.title, 'Umumy');
    expect(c.templateById(shared.id)!.title, 'Umumy');
  });

  test('ziyaret başlatılır: sorular anlık görüntü; şablon değişse de eski ziyaret değişmez', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo, required: true))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'ABC Ltd', title: 'Ilkinji');
    expect(v.status, VisitStatus.inProgress);
    expect(v.startedAt, isNotNull);
    expect(v.locationName, 'ABC Ltd');
    expect(v.questions.single.sourceId, a.id);
    expect(c.templateById(a.id)!.lastUsedAt, isNotNull);
    await c.updateTemplate(c.templateById(a.id)!.copyWith(title: 'A-täze'));
    await c.archiveTemplate(a.id);
    final again = await qa();
    expect(again.visitById(v.id)!.questions.single.title, 'A');
  });

  test('planlanan ziyaret, durumlar, tarih alanları; yer için ziyaretler en yeni önce', () async {
    final c = await qa();
    final v1 = await c.startVisit('p1', 'P', title: '1', plannedAt: DateTime(2026, 12, 1), start: false);
    expect(v1.status, VisitStatus.planned);
    expect(v1.startedAt, isNull);
    final v2 = await c.startVisit('p1', 'P', title: '2', plannedAt: DateTime(2026, 12, 5), start: false);
    await c.setVisitStatus(v1.id, VisitStatus.inProgress);
    expect(c.visitById(v1.id)!.startedAt, isNotNull);
    await c.setVisitStatus(v1.id, VisitStatus.completed);
    expect(c.visitById(v1.id)!.endedAt, isNotNull);
    await c.updateVisit(v2.id, notes: 'bellik');
    expect(c.visitById(v2.id)!.notes, 'bellik');
    expect(c.visitsFor('p1').map((v) => v.title), ['2', '1']);
  });

  test('cevaplar kaydedilir: değer, N/A, not, takip; değer N/A işaretini kaldırır', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.number))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'P');
    final qid = v.questions.single.id;
    await c.setNotApplicable(v.id, qid, true);
    expect(c.answerOf(v.id, qid)!.status, AnswerStatus.notApplicable);
    await c.setAnswer(v.id, qid, const NumberValue(500, 'PCS'));
    expect(c.answerOf(v.id, qid)!.status, AnswerStatus.answered);
    await c.setNote(v.id, qid, 'nusga bar');
    await c.setFollowUp(v.id, qid, on: true, date: () => DateTime(2026, 12, 20), note: 'Katalog');
    final again = await qa();
    final ans = again.answerOf(v.id, qid)!;
    expect(ans.value, const NumberValue(500, 'PCS'));
    expect(ans.note, 'nusga bar');
    expect(ans.followUpDate, DateTime(2026, 12, 20));
    expect(ans.updatedAt, isNotNull);
    expect(again.pendingFollowUps.single.question.id, qid);
    await again.setFollowUp(v.id, qid, done: true);
    expect(again.pendingFollowUps, isEmpty);
  });

  test('fotoğraf ve belge ekleri; belge kaldırmak yalnız bağlantıyı siler, ziyaret silmek fotoğrafları siler',
      () async {
    final photos = FakePhotos()..next = ['/photos/a.jpg', '/photos/b.jpg'];
    final c = await qa(photos);
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'P');
    final qid = v.questions.single.id;
    await c.addPhotos(v.id, qid, PhotoSource.gallery);
    await c.attachDocuments(v.id, qid, ['doc1', 'doc2', 'doc1']);
    var atts = c.answerOf(v.id, qid)!.attachments;
    expect(
        atts.where((x) => x.kind == AttachmentKind.photo).map((x) => x.photoPath), ['/photos/a.jpg', '/photos/b.jpg']);
    expect(atts.where((x) => x.kind == AttachmentKind.document).map((x) => x.documentId), ['doc1', 'doc2']);
    final doc1 = atts.firstWhere((x) => x.documentId == 'doc1');
    await c.removeAttachment(v.id, qid, doc1.id);
    expect(photos.deleted, isEmpty);
    final pa = atts.firstWhere((x) => x.photoPath == '/photos/a.jpg');
    await c.removeAttachment(v.id, qid, pa.id);
    expect(photos.deleted, ['/photos/a.jpg']);
    await c.deleteVisit(v.id);
    expect(photos.deleted, ['/photos/a.jpg', '/photos/b.jpg']);
    expect(c.visitById(v.id), isNull);
  });

  test('wideo ekleri: goşulýar, düşündiriş; aýyrmak faýly pozmaýar (paýlaşylýar); ýapyk ziyaretde goşulmaýar',
      () async {
    final photos = FakePhotos();
    final c = await qa(photos);
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'P');
    final qid = v.questions.single.id;
    final vid = AnswerAttachment(
        id: 'v1',
        kind: AttachmentKind.video,
        photoPath: '/videos/x.mp4',
        size: 2048,
        durationMs: 9000,
        createdAt: DateTime(2026));
    await c.addAttachments(v.id, qid, [vid]);
    await c.setAttachmentCaption(v.id, qid, 'v1', ' liniýa işleýär ');
    final x = c.answerOf(v.id, qid)!.attachments.single;
    expect((x.kind, x.size, x.durationMs, x.caption), (AttachmentKind.video, 2048, 9000, 'liniýa işleýär'));
    expect(c.referencedMedia(), {'/videos/x.mp4'});
    final again = await qa();
    expect(again.answerOf(v.id, qid)!.attachments.single.durationMs, 9000);
    await c.removeAttachment(v.id, qid, 'v1');
    expect(photos.deleted, isEmpty);
    expect(c.referencedMedia(), isEmpty);
    await c.setVisitStatus(v.id, VisitStatus.completed);
    await c.addAttachments(v.id, qid, [vid]);
    expect(c.answerOf(v.id, qid)!.attachments, isEmpty);
  });

  test('karşılaştırma kaynak soru id ile eşler; farkları işaretler', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    final b = (await c.createTemplate(title: 'B', type: AnswerType.shortText))!;
    await c.assign('p1', [a.id, b.id]);
    final v1 = await c.startVisit('p1', 'P');
    await c.setAnswer(v1.id, v1.questions[0].id, const YesNoValue(YesNo.no));
    await c.setAnswer(v1.id, v1.questions[1].id, const TextValue('x'));
    await c.updateTemplate(a.copyWith(title: 'A (täze ady)'));
    await c.unassign('p1', b.id);
    final v2 = await c.startVisit('p1', 'P');
    await c.setAnswer(v2.id, v2.questions[0].id, const YesNoValue(YesNo.yes));
    final rows = c.compare(v1.id, v2.id);
    expect(rows, hasLength(2));
    final ra = rows.firstWhere((r) => r.sourceId == a.id);
    expect((ra.a!.title, ra.b!.title), ('A', 'A (täze ady)'));
    expect(ra.changed, isTrue);
    final rb = rows.firstWhere((r) => r.sourceId == b.id);
    expect(rb.b, isNull);
  });

  test('arama: başlık, cevap, not, etiket, grup, yer adı; sonuç ziyaret ve soruyu gösterir', () async {
    final c = await qa();
    final g = (await c.createGroup('Logistika'))!;
    final a = (await c.createTemplate(
      title: 'Eltip berýärlermi?',
      type: AnswerType.singleChoice,
      options: const ['Howa deňiz', 'Demir ýol'],
      tags: const ['ulag'],
      groupId: g.id,
    ))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'Yiwu Market');
    final q = v.questions.single;
    await c.setAnswer(v.id, q.id, ChoiceValue(q.options[1].id));
    await c.setNote(v.id, q.id, 'Konteýner 40ft');
    for (final term in ['eltip', 'demir', 'konteýner', 'ULAG', 'logist', 'yiwu']) {
      final hits = c.search(term);
      expect(hits.map((h) => (h.visitId, h.questionId)), contains((v.id, q.id)), reason: term);
    }
    expect(c.search('zzz'), isEmpty);
    expect(c.search(' '), isEmpty);
  });

  test('silinen yerin atamaları temizlenir, ziyaretleri kalır', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'Eski ýer');
    await c.pruneLocations({'p2'});
    expect(c.questionsFor('p1'), isEmpty);
    expect(c.visitById(v.id)!.locationName, 'Eski ýer');
  });

  test('bozuk kayıt: boş açılır ve ham veri yedeklenir', () async {
    SharedPreferences.setMockInitialValues({'qa_v1': '{bozuk'});
    final c = await qa();
    expect(c.libraryQuestions, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('qa_v1_corrupt'), '{bozuk');
  });

  test('büyük veri: 500 soru, 200 ziyaret yüklenir ve aranır', () async {
    final c = await qa();
    final ids = <String>[];
    for (var i = 0; i < 500; i++) {
      ids.add((await c.createTemplate(title: 'Sorag $i', type: AnswerType.shortText))!.id);
    }
    await c.assign('p1', ids.take(50).toList());
    for (var i = 0; i < 200; i++) {
      await c.startVisit('p1', 'P', title: 'V$i');
    }
    final sw = Stopwatch()..start();
    final again = await qa();
    final hits = again.search('sorag 4');
    sw.stop();
    expect(again.visitsFor('p1'), hasLength(200));
    expect(hits, isNotEmpty);
    expect(sw.elapsedMilliseconds, lessThan(3000));
  });

  test('art arda değişiklikler toplu yazılır; beklenince sonuncusu kalıcıdır', () async {
    final st = CountingStorage();
    final c = QaController(storage: st, photos: FakePhotos());
    await c.load();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.shortText))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'P');
    final q = v.questions.single.id;
    st.writes = 0;
    await Future.wait([for (var i = 0; i < 20; i++) c.setNote(v.id, q, 'not $i')]);
    expect(st.writes, lessThan(5));
    final again = await qa();
    expect(again.answerOf(v.id, q)!.note, 'not 19');
  });

  test('tamamlanan / ýatyrylan ziyaret kilitli: cevap, not, ek değişmez; takip değişir; açılınca düzenlenir', () async {
    final photos = FakePhotos();
    final c = await qa(photos);
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    await c.assign('p1', [a.id]);
    final v = await c.startVisit('p1', 'P');
    final q = v.questions.single.id;
    await c.setAnswer(v.id, q, const YesNoValue(YesNo.yes));
    await c.setVisitStatus(v.id, VisitStatus.completed);
    expect(c.isLocked(v.id), isTrue);
    await c.setAnswer(v.id, q, const YesNoValue(YesNo.no));
    await c.setNotApplicable(v.id, q, true);
    await c.setNote(v.id, q, 'x');
    await c.addPhotos(v.id, q, PhotoSource.camera);
    await c.attachDocuments(v.id, q, ['d']);
    final ans = c.answerOf(v.id, q)!;
    expect(
        (ans.value, ans.notApplicable, ans.note, ans.attachments.length), (const YesNoValue(YesNo.yes), false, '', 0));
    await c.setFollowUp(v.id, q, on: true, note: 'soň');
    expect(c.answerOf(v.id, q)!.followUpNote, 'soň');
    await c.setVisitStatus(v.id, VisitStatus.inProgress);
    expect(c.isLocked(v.id), isFalse);
    expect(c.visitById(v.id)!.endedAt, isNull);
    await c.setAnswer(v.id, q, const YesNoValue(YesNo.no));
    expect(c.answerOf(v.id, q)!.value, const YesNoValue(YesNo.no));
    await c.setVisitStatus(v.id, VisitStatus.cancelled);
    expect(c.isLocked(v.id), isTrue);
  });

  test('arşiv: silinen kütüphane soruları listelenir ve dikeldilir (yer atamaları dönmez)', () async {
    final c = await qa();
    final a = (await c.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    final b = (await c.createTemplate(title: 'B', type: AnswerType.yesNo))!;
    await c.createTemplate(title: 'Diňe şu ýer', type: AnswerType.yesNo, locationOnly: 'p1');
    await c.assign('p1', [a.id]);
    await c.archiveTemplate(a.id);
    expect(c.archivedQuestions.map((t) => t.title), ['A']);
    await c.restoreTemplate(a.id);
    expect(c.archivedQuestions, isEmpty);
    expect(c.libraryQuestions.map((t) => t.id), [a.id, b.id]);
    expect(c.questionsFor('p1').map((t) => t.title), ['Diňe şu ýer']);
  });

  test('resminamadan import: bir ýazgy, täze ýa-da şol atly topar, bölüm = tag; boş sorag goşulmaýar', () async {
    final st = CountingStorage();
    final c = QaController(storage: st, photos: FakePhotos());
    await c.load();
    final old = await c.createGroup('HIL');
    final before = st.writes;
    final n = await c.importQuestions(
      groupName: ' HIL ',
      type: AnswerType.longText,
      items: const [
        QuestionImportItem(section: 'A. Ýüplük', text: 'Dtex näçe?'),
        QuestionImportItem(section: '', text: ' '),
        QuestionImportItem(section: '', text: 'Kepillik?'),
      ],
    );
    expect(n, 2);
    expect(st.writes, before + 1);
    expect(c.groups, hasLength(1));
    expect(c.libraryQuestions.map((q) => (q.title, q.tags.join('|'), q.groupId, q.type)), [
      ('Dtex näçe?', 'A. Ýüplük', old!.id, AnswerType.longText),
      ('Kepillik?', '', old.id, AnswerType.longText),
    ]);
    await c.importQuestions(
        groupName: 'Towlaýjy',
        type: AnswerType.shortText,
        items: const [QuestionImportItem(section: '', text: 'TFO?')]);
    expect(c.groups.map((g) => g.name), ['HIL', 'Towlaýjy']);
    expect(c.libraryQuestions.last.groupId, c.groups.last.id);
    final again = QaController(storage: Storage(), photos: FakePhotos());
    await again.load();
    expect(again.libraryQuestions, hasLength(3));
  });

  test('kitaphanada şol bir sorag barmy: boşluk we baş harp hasaba alynmaýar', () async {
    final c = await qa();
    await c.createTemplate(title: 'Dtex  näçe?', type: AnswerType.shortText);
    expect(c.hasQuestion(' dtex näçe? '), isTrue);
    expect(c.hasQuestion('Kepillik?'), isFalse);
  });
}
