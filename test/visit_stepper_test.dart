import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/qa.dart';

import 'visit_screen_test.dart' show seed, openVisit, tapKey, qid, ans;

/// Kartı görünen sorular (yalnız bir tane olmalı).
Finder cards() =>
    find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('vq-card-'));

void main() {
  testWidgets('tek sorag görünýär; Indiki / Yzyna; ilkinjide Yzyna, soňkyda Indiki ýapyk', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    expect(cards(), findsOneWidget);
    expect(find.byKey(ValueKey('vq-card-${qid(v, 0)}')), findsOneWidget);
    expect(find.text('1 / 7'), findsOneWidget);
    expect(t.widget<ButtonStyleButton>(find.byKey(const ValueKey('vs-prev'))).onPressed, isNull);
    await tapKey(t, 'vs-next');
    expect(find.byKey(ValueKey('vq-card-${qid(v, 1)}')), findsOneWidget);
    expect(find.text('2 / 7'), findsOneWidget);
    await tapKey(t, 'vs-prev');
    expect(find.byKey(ValueKey('vq-card-${qid(v, 0)}')), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tapKey(t, 'vs-next');
    }
    expect(find.text('7 / 7'), findsOneWidget);
    expect(t.widget<ButtonStyleButton>(find.byKey(const ValueKey('vs-next'))).onPressed, isNull);
    expect(find.byKey(const ValueKey('visit-complete')), findsOneWidget); // soňky soragyň aşagynda
    expect(find.byType(BackButton), findsOneWidget); // panel bar bolsa-da yza ok galýar
  });

  testWidgets('çep panel: jemler, Jogapsyz / Jogaply sanawy, basanyňda şol soraga geçýär', (t) async {
    final (c, v) = await seed();
    await openVisit(t, c, v);
    await tapKey(t, 'vq-${qid(v, 0)}-yes');
    expect(ans(c, v, 0).status, AnswerStatus.answered);
    await tapKey(t, 'vs-menu');
    expect(find.byKey(const ValueKey('vs-panel')), findsOneWidget);
    // adaty: jogapsyzlar
    expect(find.byKey(ValueKey('vs-q-${qid(v, 0)}')), findsNothing);
    expect(find.byKey(ValueKey('vs-q-${qid(v, 4)}')), findsOneWidget);
    await tapKey(t, 'vs-tab-answered');
    expect(find.byKey(ValueKey('vs-q-${qid(v, 0)}')), findsOneWidget);
    expect(find.byKey(ValueKey('vs-q-${qid(v, 4)}')), findsNothing);
    await tapKey(t, 'vs-tab-unanswered');
    await tapKey(t, 'vs-q-${qid(v, 4)}');
    expect(find.byKey(const ValueKey('vs-panel')), findsNothing); // panel ýapyldy
    expect(find.byKey(ValueKey('vq-card-${qid(v, 4)}')), findsOneWidget);
    expect(find.text('5 / 7'), findsOneWidget);
  });
}
