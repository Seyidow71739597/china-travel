import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_planner/models/qa.dart';

import 'proc_form_test.dart' show openForm, setup;
import 'proc_screen_test.dart' show tapKey;

void main() {
  testWidgets('soragnama: «…» menýu — hökmany we bulanyk tassyklama bilen aýyrmak', (t) async {
    final (c, l) = await setup();
    final a = (await c.qa.createTemplate(title: 'Kuwwaty', type: AnswerType.number))!;
    await c.procurement.addToForm(l.id, [a.id]);
    await openForm(t, c, l);
    expect(find.byKey(ValueKey('fq-del-${a.id}')), findsNothing); // göni ✕ ýok

    await tapKey(t, 'fq-menu-${a.id}');
    await tapKey(t, 'fq-req-${a.id}');
    expect(c.procurement.formDraft(l.id)!.single.required, isTrue);

    await tapKey(t, 'fq-menu-${a.id}');
    await tapKey(t, 'fq-del-${a.id}');
    expect(find.byWidgetPredicate((w) => w is BackdropFilter && w.filter is ImageFilter), findsOneWidget);
    expect(find.text('Hakykatdan aýyrmak isleýärsiňizmi?'), findsOneWidget);
    expect(find.descendant(of: find.byType(Dialog), matching: find.text('Kuwwaty')), findsOneWidget);
    await tapKey(t, 'rm-no');
    expect(c.procurement.formDraft(l.id), hasLength(1));

    await tapKey(t, 'fq-menu-${a.id}');
    await tapKey(t, 'fq-del-${a.id}');
    await tapKey(t, 'qa-confirm-delete');
    expect(c.procurement.formDraft(l.id), isEmpty);
  });
}
