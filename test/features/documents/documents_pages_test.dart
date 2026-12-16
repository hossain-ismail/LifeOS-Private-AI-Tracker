import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/documents/domain/document.dart';
import 'package:lifeos/features/documents/presentation/document_form_page.dart';
import 'package:lifeos/features/documents/presentation/documents_page.dart';

import '../../support/open_screen.dart';
import 'fakes.dart';

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  late FakeDocumentRepository repo;

  Future<void> openList(
    WidgetTester t, {
    bool bengali = false,
    bool withSample = true,
    String route = AppRoutes.documents,
  }) async {
    repo = FakeDocumentRepository();
    if (withSample) {
      await repo.add(
        const DocumentDraft(
          title: 'Dr Rahman',
          type: DocumentType.prescription,
          body: 'Napa 500 twice daily after food.',
        ),
        ['Napa 500 twice daily after food.'],
      );
    }
    await openScreen(
      t,
      route,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      documents: repo,
    );
    await settle(t);
  }

  Finder field(int i) => find.byType(TextField).at(i);

  testWidgets('an empty list explains what the screen is for', (t) async {
    await openList(t, withSample: false);
    expect(find.byType(DocumentsPage), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.textContaining('Nothing is uploaded'), findsOneWidget);
  });

  testWidgets('a document shows its title, kind and the start of its text', (
    t,
  ) async {
    await openList(t);
    expect(find.text('Dr Rahman'), findsOneWidget);
    expect(find.textContaining('Prescription ·'), findsOneWidget);
    expect(find.text('Napa 500 twice daily after food.'), findsOneWidget);
    expect(find.text('No documents yet'), findsNothing);
  });

  testWidgets(
    'adding a document saves it trimmed, with its passages, and returns to the list',
    (t) async {
      await openList(t, withSample: false);
      await t.tap(find.byIcon(Icons.add));
      await settle(t);
      expect(find.byType(DocumentFormPage), findsOneWidget);
      await t.tap(find.text('Report'));
      await t.enterText(field(0), '  Blood test  ');
      await t.enterText(
        field(1),
        '  Sugar fasting 6.5\n\nCholesterol normal  ',
      );
      await t.tap(find.text('Save'));
      await settle(t);
      expect(find.byType(DocumentsPage), findsOneWidget);
      expect(repo.items.single.title, 'Blood test');
      expect(repo.items.single.type, DocumentType.report);
      expect(repo.items.single.body, 'Sugar fasting 6.5\n\nCholesterol normal');
      expect(repo.passages[repo.items.single.id], [
        'Sugar fasting 6.5',
        'Cholesterol normal',
      ]);
      expect(find.text('Blood test'), findsOneWidget);
    },
  );

  testWidgets('an empty title or text shows an error and saves nothing', (
    t,
  ) async {
    await openList(t, withSample: false);
    await t.tap(find.byIcon(Icons.add));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.text('Give it a title.'), findsOneWidget);
    await t.enterText(field(0), 'Title only');
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.text('Write or paste some text.'), findsOneWidget);
    expect(repo.items, isEmpty);
    expect(find.byType(DocumentFormPage), findsOneWidget);
  });

  testWidgets('typing again clears the error', (t) async {
    await openList(t, withSample: false);
    await t.tap(find.byIcon(Icons.add));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    await t.enterText(field(0), 'x');
    await settle(t);
    expect(find.text('Give it a title.'), findsNothing);
  });

  testWidgets('a too long text is refused with the limit in the message', (
    t,
  ) async {
    await openList(t, withSample: false);
    await t.tap(find.byIcon(Icons.add));
    await settle(t);
    await t.enterText(field(0), 'Big');
    await t.enterText(field(1), 'a' * 20001);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.textContaining('at most 20000 letters'), findsOneWidget);
    expect(repo.items, isEmpty);
  });

  testWidgets('tapping a document opens it for editing; saving updates it', (
    t,
  ) async {
    await openList(t);
    await t.tap(find.text('Dr Rahman'));
    await settle(t);
    expect(find.text('Edit document'), findsOneWidget);
    expect(find.text('Napa 500 twice daily after food.'), findsOneWidget);
    await t.enterText(field(1), 'Napa 500 once daily.');
    await t.tap(find.text('Save'));
    await settle(t);
    expect(repo.items.single.body, 'Napa 500 once daily.');
    expect(repo.passages[repo.items.single.id], ['Napa 500 once daily.']);
    expect(find.text('Napa 500 once daily.'), findsOneWidget);
  });

  testWidgets('delete asks first; cancelling keeps the document', (t) async {
    await openList(t);
    await t.tap(find.text('Dr Rahman'));
    await settle(t);
    await t.ensureVisible(find.text('Delete document'));
    await t.tap(find.text('Delete document'));
    await settle(t);
    expect(find.text('Delete this document?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(repo.items, hasLength(1));
  });

  testWidgets('confirming delete removes the document and its passages', (
    t,
  ) async {
    await openList(t);
    final id = repo.items.single.id;
    await t.tap(find.text('Dr Rahman'));
    await settle(t);
    await t.ensureVisible(find.text('Delete document'));
    await t.tap(find.text('Delete document'));
    await settle(t);
    await t.tap(find.text('Delete').last);
    await settle(t);
    expect(repo.items, isEmpty);
    expect(repo.passages.containsKey(id), isFalse);
    expect(find.byType(DocumentsPage), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets('Bangla: texts, and Bangla in the fields', (t) async {
    await openList(t, bengali: true, withSample: false);
    expect(find.text('এখনো কোনো ডকুমেন্ট নেই'), findsOneWidget);
    await t.tap(find.byIcon(Icons.add));
    await settle(t);
    await t.tap(find.text('সংরক্ষণ করুন'));
    await settle(t);
    expect(find.text('একটি শিরোনাম দিন।'), findsOneWidget);
    await t.enterText(field(0), 'ডাঃ করিম');
    await t.enterText(field(1), 'প্রতিদিন রাতে একটি ওষুধ খাবেন।');
    await t.tap(find.text('সংরক্ষণ করুন'));
    await settle(t);
    expect(find.text('ডাঃ করিম'), findsOneWidget);
    expect(repo.items.single.body, 'প্রতিদিন রাতে একটি ওষুধ খাবেন।');
  });
}
