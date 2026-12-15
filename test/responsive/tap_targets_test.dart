import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';

import '../features/finance/fakes.dart';
import '../support/open_screen.dart';

/// Everything a screen reader announces as a button must be at least 48 by 48
/// logical pixels, also on the smallest phone, where sizes scale down. This
/// reads the accessibility tree, so it catches every button without a list.
void main() {
  tearDown(Get.reset);

  /// Every button our own code marks with `Semantics(button: true)`, with its
  /// size on the screen. Material's own buttons (FilledButton, TextButton,
  /// chips) pad themselves to 48 and are skipped. Measuring the widget (not
  /// the accessibility rectangle) avoids sizes cut short by scrolling.
  List<(String, Size)> buttons(WidgetTester tester) {
    final found = <(String, Size)>[];
    for (final element
        in find
            .byWidgetPredicate(
              (w) => w is Semantics && (w.properties.button ?? false),
            )
            .evaluate()) {
      final inMaterialButton = find
          .ancestor(
            of: find.byWidget(element.widget),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is ButtonStyleButton ||
                  w is ActionChip ||
                  w is InputChip ||
                  w is ChoiceChip ||
                  w is PopupMenuButton ||
                  w is ListTile,
            ),
          )
          .evaluate()
          .isNotEmpty;
      if (inMaterialButton) continue;
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize) continue;
      final label =
          (element.widget as Semantics).properties.label ?? '(no label)';
      found.add((label, box.size));
    }
    return found;
  }

  /// Some screens animate forever, so wait a fixed short time instead of
  /// waiting for stillness.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  const sizes = {
    'small phone 320x568': Size(320, 568),
    'phone 360x640': Size(360, 640),
  };

  for (final size in sizes.entries) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('every button is at least 48 x 48 · ${size.key} · '
          'text ×$scale', (tester) async {
        final accounts = FakeAccountRepository.sample();
        final txs = FakeTransactionRepository.sample(accounts);

        Future<void> check(String screen) async {
          await settle(tester);
          for (final (label, s) in buttons(tester)) {
            expect(
              s.width >= 47.9 && s.height >= 47.9,
              isTrue,
              reason:
                  '$screen: "$label" is ${s.width.toStringAsFixed(1)} x '
                  '${s.height.toStringAsFixed(1)}',
            );
          }
        }

        await openScreen(
          tester,
          AppRoutes.shell,
          size: size.value,
          textScale: scale,
          accounts: accounts,
          transactions: txs,
          budgets: FakeBudgetRepository.sample(),
        );
        await check('Home');

        await tester.tap(
          find.descendant(
            of: find.byType(AppBottomBar),
            matching: find.text('Money'),
          ),
        );
        await check('Money');

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await check('Add expense');
      });
    }
  }

  for (final route in [
    AppRoutes.welcome,
    AppRoutes.profileSetup,
    AppRoutes.settings,
    AppRoutes.accounts,
    AppRoutes.accountForm,
    AppRoutes.categories,
    AppRoutes.categoryForm,
    AppRoutes.budgets,
    AppRoutes.reports,
  ]) {
    testWidgets('every button is at least 48 x 48 · $route · 320 wide', (
      tester,
    ) async {
      await openScreen(
        tester,
        route,
        size: const Size(320, 568),
        textScale: 2,
        accounts: FakeAccountRepository.sample(),
        budgets: FakeBudgetRepository.sample(),
      );
      await settle(tester);
      for (final (label, s) in buttons(tester)) {
        expect(
          s.width >= 47.9 && s.height >= 47.9,
          isTrue,
          reason:
              '$route: "$label" is ${s.width.toStringAsFixed(1)} x '
              '${s.height.toStringAsFixed(1)}',
        );
      }
    });
  }
}
