import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/photo_service.dart';
import 'package:travel_planner/services/video_service.dart';
import 'package:travel_planner/state/app_controller.dart';

import 'proc_screen_test.dart' show FakeLocation, FakePhotos;

class FakeVideos implements VideoService {
  List<PickedVideo> next = const [];
  List<({String path, int size})> stored = const [];
  final deleted = <String>[];
  @override
  Future<List<PickedVideo>> pick(PhotoSource source) async => next;
  @override
  Future<List<({String path, int size})>> files() async => stored;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

Future<(AppController, FakeVideos)> app([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final v = FakeVideos();
  final c = AppController(
      apiKey: '', location: FakeLocation(), reachability: () async => true, photos: FakePhotos(), videos: v);
  await c.load();
  return (c, v);
}

void main() {
  test('wideo we foto ekleri saýlanýar: görnüş, ululyk, dowamlylyk', () async {
    final (c, v) = await app();
    v.next = const [PickedVideo(path: '/videos/a.mp4', size: 1000, durationMs: 4200)];
    final vs = await c.pickVideoAttachments(PhotoSource.camera);
    expect((vs.single.kind, vs.single.photoPath, vs.single.size, vs.single.durationMs),
        (AttachmentKind.video, '/videos/a.mp4', 1000, 4200));
    final ps = await c.pickPhotoAttachments(PhotoSource.gallery);
    expect((ps.single.kind, ps.single.photoPath), (AttachmentKind.photo, '/p/logo.png'));
    expect(vs.single.id, isNot(ps.single.id));
  });

  test('wideo ammary: jemi we ulanylmaýanlar; arassalamak diňe ulanylmaýanlary pozýar', () async {
    final (c, v) = await app();
    v.stored = const [(path: '/videos/a.mp4', size: 100), (path: '/videos/b.mp4', size: 50)];
    final s = (await c.procurement.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.procurement.addMedia(s.id, [
      AnswerAttachment(id: 'x', kind: AttachmentKind.video, photoPath: '/videos/a.mp4', createdAt: DateTime(2026)),
    ]);
    final st = await c.videoStorage();
    expect((st.count, st.bytes, st.unusedCount, st.unusedBytes), (2, 150, 1, 50));
    expect(await c.cleanUnusedVideos(), 1);
    expect(v.deleted, ['/videos/b.mp4']);
  });

  test('bozuk maglumatyň ätiýaçlygy bar bolsa arassalanmaýar (wideolar ýitmesin)', () async {
    final (c, v) = await app({'proc_v1_corrupt': '{'});
    v.stored = const [(path: '/videos/a.mp4', size: 100)];
    expect(await c.cleanUnusedVideos(), isNull);
    expect(v.deleted, isEmpty);
  });
}
