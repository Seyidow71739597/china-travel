import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/leg.dart';
import 'package:travel_planner/models/place.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/file_service.dart';
import 'package:travel_planner/services/location_service.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/state/app_controller.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/qa/qa_widgets.dart' show VisitDialog;

class FakeLocation implements LocationService {
  @override
  Future<LatLng?> current() async => null;
}

class FakePhotos implements PhotoService {
  var n = 0;
  final deleted = <String>[];
  @override
  Future<List<String>> pick(PhotoSource source) async =>
      source == PhotoSource.camera ? ['/p/${n++}.jpg'] : ['/p/${n++}.jpg', '/p/${n++}.jpg'];
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class FakeFiles implements FileService {
  List<PickedDoc> next = const [PickedDoc(name: 'Price.pdf', ext: 'pdf', size: 2048, path: '/files/p.pdf')];
  final deleted = <String>[];
  @override
  Future<List<PickedDoc>> pick() async => next;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

/// A yeri, her türden bir soru (sırası: yesNo, kısa, uzun, sayı, tek, çok, tarih) ve bir ziyaret.
Future<(AppController, Visit)> seed(
    {bool start = true, bool requiredFirst = false, PhotoService? photos, FileService? files}) async {
  SharedPreferences.setMockInitialValues({});
  final c =
      AppController(apiKey: '', location: FakeLocation(), reachability: () async => true, photos: photos, files: files);
  await c.load();
  await c.addPlace(const Place(id: 'A', name: 'Bazar A', lat: 30.1, lng: 120.0));
  final ids = <String>[];
  for (final (title, type) in [
    ('Zawodmy?', AnswerType.yesNo),
    ('Kompaniýanyň ady', AnswerType.shortText),
    ('Önümçilik barada', AnswerType.longText),
    ('MOQ', AnswerType.number),
    ('Töleg', AnswerType.singleChoice),
    ('Ulag', AnswerType.multiChoice),
    ('Nusga senesi', AnswerType.date),
  ]) {
    final q = await c.qa.createTemplate(
      title: title,
      type: type,
      options: const ['Bir', 'Iki', 'Üç'],
      required: requiredFirst && type == AnswerType.yesNo,
    );
    ids.add(q!.id);
  }
  await c.qa.assign('A', ids);
  final v = await c.qa.startVisit('A', 'Bazar A', title: 'Ilkinji', start: start);
  return (c, v);
}

Future<void> tapKey(WidgetTester t, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

Future<void> typeKey(WidgetTester t, String key, String text) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(ValueKey(key)), text);
  await t.pump(const Duration(milliseconds: 600)); // otomatik kayıt gecikmesi
  await t.pumpAndSettle();
}

/// Harita → yer detayı → Soraglar → ziyaret.
Future<void> openVisit(WidgetTester t, AppController c, Visit v) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ChangeNotifierProvider.value(value: c, child: const TravelApp()));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('sheet-open')));
  await t.pumpAndSettle();
  await t.tap(find.text('Bazar A'));
  await t.pumpAndSettle();
  await tapKey(t, 'place-qa');
  // ziyaretler listenin altında; yedi sorudan sonra görünene kadar kaydır
  await t.scrollUntilVisible(find.byKey(ValueKey('lq-visit-${v.id}')), 300,
      scrollable: find.descendant(of: find.byKey(const ValueKey('lq-list')), matching: find.byType(Scrollable)).first);
  await tapKey(t, 'lq-visit-${v.id}');
}

/// Tarih seçicinin onay butonu (dil yedeğine göre metni değişir).
Future<void> tapOk(WidgetTester t) async {
  final ok = MaterialLocalizations.of(t.element(find.byType(DatePickerDialog))).okButtonLabel;
  await t.tap(find.text(ok));
  await t.pumpAndSettle();
}

String qid(Visit v, int i) => v.questions[i].id;

/// Görüşme ekranı tek soru gösterir: Indiki / Yzyna ile [i]. soruya gider.
Future<void> show(WidgetTester t, int i) async {
  while (true) {
    final pos = int.parse(t.widget<Text>(find.byKey(const ValueKey('vs-pos'))).data!.split(' / ').first) - 1;
    if (pos == i) return;
    await tapKey(t, pos < i ? 'vs-next' : 'vs-prev');
  }
}

QuestionAnswer ans(AppController c, Visit v, int i) => c.qa.answerOf(v.id, qid(v, i))!;

void main() {
  testWidgets('Hawa/Ýok/Degişli däl: seçilir, yeniden dokununca temizlenir; ilerleme ve kaydedildi', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    expect(find.text('0/7'), findsOneWidget);
    expect(find.byKey(const ValueKey('visit-saved')), findsNothing);
    final q = qid(v, 0);
    await tapKey(t, 'vq-$q-yes');
    expect(ans(c, v, 0).value, const YesNoValue(YesNo.yes));
    expect(find.text('1/7'), findsOneWidget);
    expect(find.byKey(const ValueKey('visit-saved')), findsOneWidget);
    // dar ekranda başlık kırpılmasın: yalnız ✓, yazı ipucunda
    expect(find.descendant(of: find.byKey(const ValueKey('visit-saved')), matching: find.byType(Text)), findsNothing);
    expect(find.byTooltip('Ýatda saklandy'), findsOneWidget);
    await tapKey(t, 'vq-$q-yes');
    expect(ans(c, v, 0).status, AnswerStatus.unanswered);
    await tapKey(t, 'vq-$q-na');
    expect(ans(c, v, 0).status, AnswerStatus.notApplicable);
  });

  testWidgets('metin ve sayı + birim otomatik kaydedilir; geçersiz sayı kaydedilmez', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    await show(t, 1);
    await typeKey(t, 'vq-${qid(v, 1)}-text', 'ABC Ltd');
    expect(ans(c, v, 1).value, const TextValue('ABC Ltd'));
    await show(t, 2);
    await typeKey(t, 'vq-${qid(v, 2)}-text', 'Iki zal.\n200 işçi.');
    expect(ans(c, v, 2).value, const TextValue('Iki zal.\n200 işçi.'));
    await show(t, 3);
    final n = qid(v, 3);
    await typeKey(t, 'vq-$n-number', 'abc');
    expect(find.text('San ýazyň'), findsOneWidget);
    expect(ans(c, v, 3).value, isNull);
    await typeKey(t, 'vq-$n-number', '1200,5');
    await typeKey(t, 'vq-$n-unit', 'PCS');
    expect(ans(c, v, 3).value, const NumberValue(1200.5, 'PCS'));
    await typeKey(t, 'vq-$n-number', '');
    expect(ans(c, v, 3).value, isNull);
  });

  testWidgets('tek ve çok seçim; metin sorusunda Degişli däl', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    final s = v.questions[4], m = v.questions[5];
    await show(t, 4);
    await tapKey(t, 'vq-${s.id}-opt-${s.options[0].id}');
    await tapKey(t, 'vq-${s.id}-opt-${s.options[2].id}');
    expect(ans(c, v, 4).value, ChoiceValue(s.options[2].id));
    await show(t, 5);
    await tapKey(t, 'vq-${m.id}-opt-${m.options[0].id}');
    await tapKey(t, 'vq-${m.id}-opt-${m.options[1].id}');
    expect(ans(c, v, 5).value, MultiChoiceValue([m.options[0].id, m.options[1].id]));
    await tapKey(t, 'vq-${m.id}-opt-${m.options[0].id}');
    expect(ans(c, v, 5).value, MultiChoiceValue([m.options[1].id]));
    await show(t, 1); // geri gelinebilir
    await tapKey(t, 'vq-${qid(v, 1)}-na');
    expect(ans(c, v, 1).status, AnswerStatus.notApplicable);
  });

  testWidgets('tarih seçilir ve temizlenir', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    final d = qid(v, 6);
    await show(t, 6);
    await tapKey(t, 'vq-$d-date');
    await tapOk(t);
    final now = DateTime.now();
    expect(ans(c, v, 6).value, DateValue(DateTime(now.year, now.month, now.day)));
    await tapKey(t, 'vq-$d-date-clear');
    expect(ans(c, v, 6).value, isNull);
  });

  testWidgets('not ve täzeden gerek (sene, bellik, ýerine ýetirildi)', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    final q = qid(v, 0);
    await tapKey(t, 'vq-$q-note-btn');
    await typeKey(t, 'vq-$q-note', 'Müdiri bilen gürleşdik');
    expect(ans(c, v, 0).note, 'Müdiri bilen gürleşdik');
    await tapKey(t, 'vq-$q-follow-btn');
    expect(ans(c, v, 0).followUp, isTrue);
    await typeKey(t, 'vq-$q-follow-note', 'Katalog iberer');
    expect(ans(c, v, 0).followUpNote, 'Katalog iberer');
    await tapKey(t, 'vq-$q-follow-date');
    await tapOk(t);
    expect(ans(c, v, 0).followUpDate, isNotNull);
    await tapKey(t, 'vq-$q-follow-done');
    expect(ans(c, v, 0).followUpDone, isTrue);
    expect(c.qa.pendingFollowUps, isEmpty);
  });

  testWidgets('planlanan ziyaret başlatılır; zorunlu kalınca onaylı tamamlanır; genel not kaydedilir', (t) async {
    final (c, v) = await seed(start: false, requiredFirst: true);
    await openVisit(t, c, v);
    expect(find.byKey(const ValueKey('visit-required-left')), findsOneWidget);
    await tapKey(t, 'visit-begin');
    expect(c.qa.visitById(v.id)!.status, VisitStatus.inProgress);
    await show(t, 6); // genel not ve tamamlama son sorudan sonra
    await typeKey(t, 'visit-notes', 'Umumy täsir gowy');
    expect(c.qa.visitById(v.id)!.notes, 'Umumy täsir gowy');
    await tapKey(t, 'visit-complete');
    expect(find.byKey(const ValueKey('visit-complete-confirm')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('visit-complete-confirm')));
    await t.pumpAndSettle();
    expect(c.qa.visitById(v.id)!.status, VisitStatus.completed);
    expect(c.qa.visitById(v.id)!.endedAt, isNotNull);
  });

  testWidgets('durum menüsünden ýatyryldy seçilir', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    await tapKey(t, 'visit-status');
    await t.tap(find.byKey(const ValueKey('visit-status-cancelled')));
    await t.pumpAndSettle();
    expect(c.qa.visitById(v.id)!.status, VisitStatus.cancelled);
  });

  testWidgets('üýtgetmek ⋮ menýusynda; başlyk iki setire çenli', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    expect(find.byKey(const ValueKey('visit-edit')), findsNothing); // üst çubukda däl
    final title = t.widget<Text>(find.descendant(of: find.byType(AppBar), matching: find.text(v.title)));
    expect(title.maxLines, 2);
    await tapKey(t, 'visit-status');
    await tapKey(t, 'visit-edit');
    expect(find.byType(VisitDialog), findsOneWidget);
  });

  testWidgets('cevaba fotoğraf: kamera ve galeri, küçük resim, büyütüp silme dosyayı da siler', (t) async {
    final photos = FakePhotos();
    final (c, v) = await seed(photos: photos);
    await openVisit(t, c, v);
    final q = qid(v, 0);
    await tapKey(t, 'vq-$q-camera');
    await tapKey(t, 'vq-$q-gallery');
    final atts = ans(c, v, 0).attachments;
    expect(atts.map((a) => a.photoPath), ['/p/0.jpg', '/p/1.jpg', '/p/2.jpg']);
    expect(find.byKey(ValueKey('vq-$q-photo-${atts[1].id}')), findsOneWidget);
    await tapKey(t, 'vq-$q-photo-${atts[1].id}');
    await t.tap(find.byKey(const ValueKey('delete-photo')));
    await t.pumpAndSettle();
    expect(ans(c, v, 0).attachments.map((a) => a.photoPath), ['/p/0.jpg', '/p/2.jpg']);
    expect(photos.deleted, ['/p/1.jpg']);
  });

  testWidgets('cevaba belge: yenisi önce Kitaphana`ya girer; bağlantıyı kaldırmak belgeyi silmez', (t) async {
    final files = FakeFiles();
    final (c, v) = await seed(files: files);
    await openVisit(t, c, v);
    final q = qid(v, 0);
    await tapKey(t, 'vq-$q-doc');
    await t.tap(find.byKey(const ValueKey('vq-doc-import')));
    await t.pumpAndSettle();
    final doc = c.library.docs.single;
    expect(doc.title, 'Price');
    final att = ans(c, v, 0).attachments.single;
    expect((att.kind, att.documentId), (AttachmentKind.document, doc.id));
    expect(find.text('Price'), findsOneWidget);
    await tapKey(t, 'vq-$q-doc');
    expect(find.byKey(ValueKey('vq-doc-pick-${doc.id}')), findsNothing); // zaten ekli
    await t.tapAt(const Offset(10, 10)); // sayfayı kapat
    await t.pumpAndSettle();
    await tapKey(t, 'vq-$q-unlink-${att.id}');
    expect(ans(c, v, 0).attachments, isEmpty);
    expect(c.library.docs, hasLength(1));
    expect(files.deleted, isEmpty);
  });

  testWidgets('Kitaphanadaky belge seçilir; silinmiş belge çökmeden «tapylmady» görünür ve kaldırılır', (t) async {
    final files = FakeFiles()..next = const [PickedDoc(name: 'Deck.pptx', ext: 'pptx', size: 10, path: '/f/d.pptx')];
    final (c, v) = await seed(files: files);
    final deck = (await c.library.importDocs()).single;
    final q = qid(v, 0);
    await c.qa.attachDocuments(v.id, q, ['ghost']);
    await openVisit(t, c, v);
    expect(find.text('Resminama tapylmady'), findsOneWidget);
    await tapKey(t, 'vq-$q-doc');
    await t.tap(find.byKey(ValueKey('vq-doc-pick-${deck.id}')));
    await t.pumpAndSettle();
    expect(ans(c, v, 0).attachments.map((a) => a.documentId), ['ghost', deck.id]);
    final ghost = ans(c, v, 0).attachments.first;
    await tapKey(t, 'vq-$q-unlink-${ghost.id}');
    expect(ans(c, v, 0).attachments.map((a) => a.documentId), [deck.id]);
    expect(find.text('Resminama tapylmady'), findsNothing);
  });

  testWidgets('tamamlanan duşuşyk kilitli: giriş ve ek düğmeleri yok, takip açık; «Täzeden aç» açar', (t) async {
    final photos = FakePhotos();
    final (c, v) = await seed(photos: photos);
    final q = qid(v, 0);
    await c.qa.addPhotos(v.id, q, PhotoSource.camera);
    await c.qa.setVisitStatus(v.id, VisitStatus.completed);
    await openVisit(t, c, v);
    expect(find.byKey(const ValueKey('visit-locked')), findsOneWidget);
    expect(find.byKey(const ValueKey('visit-complete')), findsNothing);
    for (final k in ['camera', 'gallery', 'doc']) {
      expect(find.byKey(ValueKey('vq-$q-$k')), findsNothing);
    }
    expect(find.byKey(const ValueKey('visit-complete')), findsNothing);
    await show(t, 1);
    expect(find.byKey(ValueKey('vq-${qid(v, 1)}')), findsNothing);
    expect(find.byKey(ValueKey('vq-card-${qid(v, 1)}')), findsOneWidget);
    expect(find.byKey(ValueKey('vq-${qid(v, 1)}-na')), findsNothing); // kilitli: Degişli däl yok
    await show(t, 0);
    await t.tap(find.byKey(ValueKey('vq-$q-yes')), warnIfMissed: false); // kilitli: dokunuş geçmez
    await t.pumpAndSettle();
    expect(ans(c, v, 0).value, isNull);
    // büyütülen fotoğrafta silme yok
    await tapKey(t, 'vq-$q-photo-${ans(c, v, 0).attachments.single.id}');
    expect(find.byKey(const ValueKey('delete-photo')), findsNothing);
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    // takip hâlâ düzenlenir
    await tapKey(t, 'vq-$q-follow-btn');
    await typeKey(t, 'vq-$q-follow-note', 'Baha soramaly');
    expect(ans(c, v, 0).followUpNote, 'Baha soramaly');
    await tapKey(t, 'visit-reopen');
    expect(c.qa.visitById(v.id)!.status, VisitStatus.inProgress);
    expect(find.byKey(const ValueKey('visit-locked')), findsNothing);
    await tapKey(t, 'vq-$q-yes');
    expect(ans(c, v, 0).value, const YesNoValue(YesNo.yes));
  });
}
