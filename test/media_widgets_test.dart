import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/procurement.dart';
import 'package:travel_planner/models/qa.dart';
import 'package:travel_planner/services/video_service.dart';
import 'package:travel_planner/ui/proc/answers_screen.dart';
import 'package:travel_planner/ui/proc/compare_screen.dart';
import 'package:travel_planner/ui/proc/project_screen.dart';
import 'package:travel_planner/ui/proc/supplier_editor_screen.dart';
import 'package:travel_planner/ui/qa/visit_screen.dart';
import 'package:travel_planner/ui/settings/settings_screen.dart';

import 'media_test.dart' show app;
import 'proc_answers_test.dart' show type;
import 'proc_screen_test.dart' show tapKey;
import 'setup_test.dart' show pumpApp;

const clip = PickedVideo(path: '/videos/a.mp4', size: 3 << 20, durationMs: 65000);

void main() {
  testWidgets('taslama: wideo we surat goşulýar; dowamlylyk we ululyk; düşündiriş; aýyrmak', (t) async {
    final (c, v) = await app();
    v.next = const [clip];
    final p = (await c.procurement.createProject(name: 'Zawod'))!;
    await pumpApp(t, c, ProjectScreen(projectId: p.id));
    expect(find.text('Häzirlikçe surat we wideo ýok'), findsOneWidget);
    await tapKey(t, 'project-media-video-camera');
    await tapKey(t, 'project-media-gallery');
    final media = c.procurement.media(p.id);
    expect(media.map((x) => x.kind), [AttachmentKind.video, AttachmentKind.photo]);
    expect(find.text('1:05'), findsOneWidget);

    await tapKey(t, 'media-${media.first.id}');
    expect(find.text('3.0 MB · 1:05'), findsOneWidget);
    await type(t, 'media-caption', 'liniýa işleýär');
    await t.tap(find.byType(BackButton).last);
    await t.pumpAndSettle();
    expect(c.procurement.media(p.id).first.caption, 'liniýa işleýär');

    await tapKey(t, 'media-${media.first.id}');
    await tapKey(t, 'media-delete');
    await tapKey(t, 'qa-confirm-delete');
    expect(c.procurement.media(p.id).map((x) => x.kind), [AttachmentKind.photo]);
    expect(v.deleted, isEmpty); // wideo faýly paýlaşylyp bilner: arassalamakda pozulýar
  });

  testWidgets('ýapyk taslamada medýa goşulmaýar, görünýär', (t) async {
    final (c, v) = await app();
    final p = (await c.procurement.createProject(name: 'Zawod'))!;
    await c.procurement.addMedia(p.id, [
      AnswerAttachment(
          id: 'm', kind: AttachmentKind.video, photoPath: '/videos/a.mp4', durationMs: 5000, createdAt: DateTime(2026)),
    ]);
    await c.procurement.setProjectStatus(p.id, ProjectStatus.completed);
    await pumpApp(t, c, ProjectScreen(projectId: p.id));
    expect(find.byKey(const ValueKey('project-media-video-camera')), findsNothing);
    expect(find.byKey(const ValueKey('media-m')), findsOneWidget);
  });

  testWidgets('üpjünçi kartynda medýa', (t) async {
    final (c, v) = await app();
    v.next = const [clip];
    final s = (await c.procurement.createSupplier(const SupplierDetails(name: 'A')))!;
    await pumpApp(t, c, SupplierEditorScreen(supplierId: s.id));
    await tapKey(t, 'supplier-media-video-gallery');
    expect(c.procurement.media(s.id).single.kind, AttachmentKind.video);
  });

  testWidgets('el bilen jogap: wideo, surat we resminama goşundylary', (t) async {
    final (c, v) = await app();
    v.next = const [clip];
    final pc = c.procurement;
    final p = (await pc.createProject(name: 'Zawod'))!;
    final l = (await pc.createLine(projectId: p.id, name: 'Hat'))!;
    final s = (await pc.createSupplier(const SupplierDetails(name: 'A')))!;
    await pc.addCandidate(l.id, s.id);
    final q = (await c.qa.createTemplate(title: 'Kuwwaty', type: AnswerType.number))!;
    await pc.addToForm(l.id, [q.id]);
    await pc.publishForm(l.id);
    final fq = pc.currentVersion(l.id)!.questions.single;
    await pumpApp(t, c, AnswersScreen(lineId: l.id, supplierId: s.id));
    await tapKey(t, 'ma-${fq.id}-video-camera');
    await tapKey(t, 'ma-${fq.id}-camera');
    expect(
        pc.answers(l.id, s.id, 1)[fq.id]!.attachments.map((x) => x.kind), [AttachmentKind.video, AttachmentKind.photo]);
  });

  testWidgets('ziyaret: wideo goşulýar we görünýär', (t) async {
    final (c, v) = await app();
    v.next = const [clip];
    final q = (await c.qa.createTemplate(title: 'A', type: AnswerType.yesNo))!;
    await c.qa.assign('p1', [q.id]);
    final visit = await c.qa.startVisit('p1', 'P');
    final qid = visit.questions.single.id;
    await pumpApp(t, c, VisitScreen(visitId: visit.id));
    await tapKey(t, 'vq-$qid-video-camera');
    final a = c.qa.answerOf(visit.id, qid)!.attachments.single;
    expect(a.kind, AttachmentKind.video);
    expect(find.byKey(ValueKey('media-${a.id}')), findsOneWidget);
  });

  testWidgets('sazlamalar: wideo ammary we ulanylmaýanlary arassalamak', (t) async {
    final (c, v) = await app();
    v.stored = const [(path: '/videos/a.mp4', size: 2 << 20), (path: '/videos/b.mp4', size: 1 << 20)];
    final s = (await c.procurement.createSupplier(const SupplierDetails(name: 'A')))!;
    await c.procurement.addMedia(s.id, [
      AnswerAttachment(id: 'x', kind: AttachmentKind.video, photoPath: '/videos/a.mp4', createdAt: DateTime(2026)),
    ]);
    await pumpApp(t, c, const SettingsScreen());
    await t.dragUntilVisible(
        find.byKey(const ValueKey('storage-clean')), find.byType(Scrollable).first, const Offset(0, -200));
    await t.pumpAndSettle();
    expect(find.text('2 · 3.0 MB'), findsOneWidget);
    expect(find.text('Ulanylmaýar: 1 · 1.0 MB'), findsOneWidget);
    await tapKey(t, 'storage-clean');
    expect(find.textContaining('1 wideo pozular'), findsOneWidget);
    await tapKey(t, 'qa-confirm-delete');
    expect(v.deleted, ['/videos/b.mp4']);
    expect(find.text('1 wideo pozuldy'), findsOneWidget);
  });

  testWidgets('deňeşdirmek: jogabyň wideosy öýjükde açylýar (diňe görmek)', (t) async {
    final (c, _) = await app();
    final pc = c.procurement;
    final p = (await pc.createProject(name: 'Zawod'))!;
    final l = (await pc.createLine(projectId: p.id, name: 'Hat'))!;
    final s = (await pc.createSupplier(const SupplierDetails(name: 'A')))!;
    await pc.addCandidate(l.id, s.id);
    final q = (await c.qa.createTemplate(title: 'Kuwwaty', type: AnswerType.number))!;
    await pc.addToForm(l.id, [q.id]);
    await pc.publishForm(l.id);
    final fq = pc.currentVersion(l.id)!.questions.single;
    await pc.setAnswerValue(l.id, s.id, 1, fq.id, const NumberValue(5));
    await pc.addAnswerAttachments(l.id, s.id, 1, fq.id, [
      AnswerAttachment(
          id: 'v', kind: AttachmentKind.video, photoPath: '/videos/a.mp4', durationMs: 3000, createdAt: DateTime(2026)),
    ]);
    await pumpApp(t, c, CompareScreen(lineId: l.id));
    await tapKey(t, 'cmp-cell-${fq.id}-${s.id}');
    await tapKey(t, 'media-v');
    expect(find.byKey(const ValueKey('media-delete')), findsNothing);
    expect(find.text('0:03'), findsOneWidget);
  });
}
