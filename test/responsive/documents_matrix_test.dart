import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/documents/domain/document.dart';

import '../features/documents/fakes.dart';
import '../support/open_screen.dart';

/// The documents list and form at every size, text scale, language and theme,
/// with long titles and long text.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> run(
    WidgetTester t,
    String route,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    final repo = FakeDocumentRepository();
    for (var i = 0; i < 4; i++) {
      await repo.add(
        DocumentDraft(
          title: bengali
              ? 'ডাঃ আব্দুর রহমান চৌধুরীর দেওয়া প্রেসক্রিপশন $i'
              : 'A very long title for a prescription from Dr Abdur Rahman Chowdhury $i',
          type: DocumentType.values[i % 3],
          body: List.filled(
            40,
            bengali
                ? 'প্রতিদিন রাতে একটি ওষুধ খাবেন।'
                : 'Take one tablet every night after food.',
          ).join(' '),
        ),
        ['x'],
      );
    }
    await openScreen(
      t,
      route,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      documents: repo,
    );
    await settle(t);
    if (route == AppRoutes.documentForm) {
      final save = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
      await t.scrollUntilVisible(
        save,
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.ensureVisible(save);
      await t.tap(save);
      await settle(t);
    }
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    for (var i = 0; i < 4; i++) {
      await t.drag(list, const Offset(0, -300));
      await settle(t);
    }
    expect(t.takeException(), isNull);
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';
        testWidgets(
          'documents list: $label',
          (t) => run(
            t,
            AppRoutes.documents,
            size.value,
            scale: scale,
            bengali: bengali,
          ),
        );
        testWidgets(
          'document form: $label',
          (t) => run(
            t,
            AppRoutes.documentForm,
            size.value,
            scale: scale,
            bengali: bengali,
          ),
        );
      }
    }
  }

  testWidgets('documents: dark, small phone, double text, Bangla', (t) async {
    await run(
      t,
      AppRoutes.documents,
      testScreenSizes.values.first,
      scale: 2,
      bengali: true,
      brightness: Brightness.dark,
    );
  });
}
