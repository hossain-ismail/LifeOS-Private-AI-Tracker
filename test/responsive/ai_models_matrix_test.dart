import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/ai/models/presentation/model_manager_controller.dart';
import 'package:lifeos/features/ai/models/presentation/models_page.dart';

import '../features/ai/models/fakes.dart';
import '../features/finance/fakes.dart';
import '../support/open_screen.dart';

/// The AI model screen at every size, at normal and double text, in both
/// languages, light and dark. A layout overflow is an exception, so "no
/// exception" means it fits.
Future<void> _scrollToDownload(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('ডাউনলোড'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<AiModelFakes> openModels(
    WidgetTester tester,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
    bool inUse = true,
  }) async {
    final f = AiModelFakes();
    final settings = FakeSettingsRepository();
    if (inUse) {
      f.store.installed.add('qwen3-0.6b-q4km');
      f.engine.loadedNow = true;
      await settings.set(ModelManagerController.selectedKey, 'qwen3-0.6b-q4km');
    }
    f.store.partial['qwen3-0.6b-q8'] = 400 * 1024 * 1024;
    await openScreen(
      tester,
      AppRoutes.aiModels,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      aiModels: f,
      settings: settings,
    );
    await settle(tester);
    expect(find.byType(ModelsPage), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'models page');
    return f;
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';
        testWidgets('models: $label', (tester) async {
          await openModels(tester, size.value, scale: scale, bengali: bengali);
          // Scroll to the end so every card is built and measured.
          await tester.drag(
            find.byType(ListView).first,
            const Offset(0, -2000),
          );
          await settle(tester);
          expect(tester.takeException(), isNull, reason: label);
        });
      }
    }
  }

  for (final size in testScreenSizes.entries) {
    testWidgets('the download question fits: ${size.key} · text ×2 · বাংলা', (
      tester,
    ) async {
      await openModels(
        tester,
        size.value,
        scale: 2,
        bengali: true,
        inUse: false,
      );
      await _scrollToDownload(tester);
      await tester.tap(find.text('ডাউনলোড').first);
      await settle(tester);
      expect(find.text('এই মডেল ডাউনলোড করবেন?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('models: dark theme, small phone, double text, Bangla', (
    tester,
  ) async {
    await openModels(
      tester,
      const Size(320, 568),
      scale: 2,
      bengali: true,
      brightness: Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'models: a long error message fits a small phone at double text',
    (tester) async {
      final f = await openModels(
        tester,
        const Size(320, 568),
        scale: 2,
        bengali: true,
        inUse: false,
      );
      f.downloader.outcome = 'hash';
      await tester.ensureVisible(find.text('ডাউনলোড').first);
      await settle(tester);
      await tester.tap(find.text('ডাউনলোড').first);
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'ডাউনলোড').last);
      await settle(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await settle(tester);
      expect(find.textContaining('ফাইলটি নষ্ট ছিল'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('every button on the model screen is at least 48 tall', (
    tester,
  ) async {
    await openModels(tester, const Size(360, 640), scale: 1, bengali: false);
    final buttons = [
      ...tester.widgetList<FilledButton>(find.byType(FilledButton)),
      ...tester.widgetList<OutlinedButton>(find.byType(OutlinedButton)),
    ];
    expect(buttons, isNotEmpty);
    for (final b
        in find
            .byWidgetPredicate((w) => w is FilledButton || w is OutlinedButton)
            .evaluate()) {
      final size = tester.getSize(find.byWidget(b.widget));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    }
  });
}
