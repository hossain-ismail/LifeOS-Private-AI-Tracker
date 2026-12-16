import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';

import '../features/ai/voice/fakes.dart';
import '../support/open_screen.dart';

/// The chat screen with the microphone: the explanation dialog, then the
/// longest message (offline language missing), at every size, text scale,
/// language and theme.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> run(
    WidgetTester t,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    final engine = FakeSpeechEngine()..available = ['xx_XX'];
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
      voice: engine,
    );
    await settle(t);
    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await t.scrollUntilVisible(find.byIcon(Icons.mic), 100, scrollable: list);
    await t.ensureVisible(find.byIcon(Icons.mic));
    await settle(t);
    await t.tap(find.byIcon(Icons.mic));
    await settle(t);
    // The explanation dialog at this size.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byType(FilledButton).last);
    await settle(t);
    // No offline speech for the language: the long message is on screen.
    await t.drag(list, const Offset(0, -200));
    await settle(t);
    expect(t.takeException(), isNull);
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';
        testWidgets(
          'voice: $label',
          (t) => run(t, size.value, scale: scale, bengali: bengali),
        );
      }
    }
  }

  testWidgets('voice: dark, small phone, double text, Bangla', (t) async {
    await run(
      t,
      testScreenSizes.values.first,
      scale: 2,
      bengali: true,
      brightness: Brightness.dark,
    );
  });
}
