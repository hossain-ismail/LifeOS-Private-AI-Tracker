import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/quickadd/presentation/quick_add_page.dart';

import '../support/open_screen.dart';

/// The Quick add screen at every size, text scale, language and theme, with
/// every kind of card on it (ready, with a problem, a question, a warning).
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  const message =
      'lunch 250 taka nagad, ajke 3 km hetechi, bazar korlam, studied 2 hours, BP 120/80 pulse 70, mangoes 5 kg';

  Future<void> run(
    WidgetTester t,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    await openScreen(
      t,
      AppRoutes.quickAdd,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      quickAdd: true,
    );
    await settle(t);
    await t.enterText(find.byKey(const Key('quick_input')), message);
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await t.scrollUntilVisible(
      find.byType(FilledButton),
      100,
      scrollable: list,
    );
    final send = find.byType(FilledButton).first;
    await t.ensureVisible(send);
    await t.tap(send);
    await settle(t);
    expect(find.byType(QuickAddPage), findsOneWidget);
    // Walk the whole list so every card is built and measured.
    for (var i = 0; i < 8; i++) {
      await t.drag(list, const Offset(0, -400));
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
          'quick add: $label',
          (t) => run(t, size.value, scale: scale, bengali: bengali),
        );
      }
    }
  }

  testWidgets(
    'quick add: dark, small phone, double text, Bangla',
    (t) => run(
      t,
      const Size(320, 568),
      scale: 2,
      bengali: true,
      brightness: Brightness.dark,
    ),
  );

  testWidgets('every button on the screen is at least 48 tall', (t) async {
    await run(t, const Size(360, 640), scale: 1, bengali: false);
    final all = find.byWidgetPredicate(
      (w) => w is FilledButton || w is OutlinedButton || w is ActionChip,
    );
    for (final e in all.evaluate()) {
      final size = t.getSize(find.byWidget(e.widget));
      expect(size.height, greaterThanOrEqualTo(47.9), reason: '${e.widget}');
    }
  });
}
