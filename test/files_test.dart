import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:office_viewer/office_viewer.dart';
import 'package:office_viewer/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:travel_planner/l10n/app_localizations.dart';
import 'package:travel_planner/models/library.dart';
import 'package:travel_planner/ui/app.dart';
import 'package:travel_planner/ui/files/document_viewer.dart';
import 'package:travel_planner/ui/files/file_format.dart';

final doc = LibraryDoc(
    id: 'a1', title: 'Price', originalFileName: 'Price.pdf', ext: 'pdf', size: 10,
    createdAt: DateTime(2026, 12, 10), path: '/files/a1.pdf');

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Widget host(Widget child) => MaterialApp(
      locale: const Locale('tk'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

void main() {
  test('formatSize', () {
    expect(formatSize(512), '512 B');
    expect(formatSize(340 * 1024), '340 KB');
    expect(formatSize((1.2 * 1024 * 1024).round()), '1.2 MB');
  });

  test('formatDate', () {
    expect(formatDate(DateTime(2026, 3, 5)), '05.03.2026');
  });

  testWidgets('görüntüleyici: bozuk dosyada tk hata ve yeniden dene', (t) async {
    final registry = OfficeEngineRegistry(engines: [FakeOfficeEngine(openError: const CorruptDocumentError('bad'))]);
    await t.pumpWidget(host(DocumentViewerScreen(doc: doc, registry: registry)));
    await settle(t);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Faýly açyp bolmady'), findsOneWidget);
    expect(find.text('Täzeden synanyş'), findsOneWidget);
  });

  testWidgets('görüntüleyici: şifreli dosyada tk şifre sorusu', (t) async {
    final registry = OfficeEngineRegistry(engines: [FakeOfficeEngine(requiredPassword: '1')]);
    await t.pumpWidget(host(DocumentViewerScreen(doc: doc, registry: registry)));
    await settle(t);
    expect(find.text('Faýl açar sözi bilen goralan'), findsOneWidget);
  });

  testWidgets('okumaya devam: PDF son sayfadan açılır, çıkarken sayfa bildirilir', (t) async {
    final registry = OfficeEngineRegistry(engines: [FakeOfficeEngine(partCount: 5)]);
    int? saved;
    final d = LibraryDoc(
        id: 'a1', title: 'Price', originalFileName: 'Price.pdf', ext: 'pdf', size: 10,
        createdAt: DateTime(2026, 12, 10), path: '/files/a1.pdf', lastPosition: 3);
    await t.pumpWidget(host(Builder(
      builder: (ctx) => TextButton(
        onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
            builder: (_) => DocumentViewerScreen(doc: d, registry: registry, onClose: (p) => saved = p))),
        child: const Text('go'),
      ),
    )));
    await t.tap(find.text('go'));
    await settle(t);
    expect(find.text('4 / 5'), findsOneWidget);
    await t.tap(find.byIcon(LucideIcons.chevronRight));
    await settle(t);
    expect(find.text('5 / 5'), findsOneWidget);
    Navigator.of(t.element(find.byType(DocumentViewerScreen))).pop();
    await settle(t);
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(DocumentViewerScreen), findsNothing);
    expect(saved, 4);
  });

  testWidgets('okumaya devam yalnız PDF ve PowerPoint: Word baştan açılır, sayfa saklanmaz', (t) async {
    final registry = OfficeEngineRegistry(engines: [FakeOfficeEngine(partCount: 5)]);
    int? saved;
    final d = LibraryDoc(
        id: 'w', title: 'Contract', originalFileName: 'Contract.docx', ext: 'docx', size: 10,
        createdAt: DateTime(2026, 12, 10), path: '/files/w.docx', lastPosition: 3);
    await t.pumpWidget(host(DocumentViewerScreen(doc: d, registry: registry, onClose: (p) => saved = p)));
    await settle(t);
    expect(find.text('1 / 5'), findsOneWidget);
    await t.pumpWidget(host(const SizedBox()));
    await settle(t);
    expect(saved, isNull);
  });
}
