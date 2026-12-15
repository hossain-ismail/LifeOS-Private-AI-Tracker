import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/dashboard/presentation/dashboard_view.dart';

import '../features/finance/fakes.dart';
import '../features/health/fakes.dart';
import '../features/time/fakes.dart';
import '../support/open_screen.dart';

/// The Home dashboard at every size, at normal and double text, in both
/// languages, light and dark, with every card filled. A layout overflow is an
/// exception, so "no exception" means it fits.
void main() {
  tearDown(Get.reset);

  Future<void> openHome(
    WidgetTester tester,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    final accounts = FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.shell,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      accounts: accounts,
      transactions: FakeTransactionRepository.sample(accounts),
      budgets: FakeBudgetRepository.sample(),
      timeEntries: FakeTimeRepository.sample(),
      health: FakeHealthRepository.sample(),
      medicines: FakeMedicineRepository.sample(),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(DashboardView), findsOneWidget);
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';
        testWidgets('Home · $label', (tester) async {
          await openHome(tester, size.value, scale: scale, bengali: bengali);
          expect(tester.takeException(), isNull, reason: 'top');

          // Every control is at least 48 high.
          for (final name in bengali ? ['সেটিংস'] : ['Settings']) {
            final rect = tester.getRect(find.bySemanticsLabel(name).first);
            expect(rect.height, greaterThanOrEqualTo(47.9), reason: name);
            expect(rect.width, greaterThanOrEqualTo(47.9), reason: name);
          }
          for (final chip in tester.widgetList<ActionChip>(
            find.byType(ActionChip),
          )) {
            expect(chip.onPressed, isNotNull);
          }

          // All the way down.
          await tester.drag(find.byType(ListView).last, const Offset(0, -4000));
          await tester.pumpAndSettle(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull, reason: 'bottom');
        });
      }
    }
  }

  for (final size in [
    testScreenSizes['small phone 320x568']!,
    testScreenSizes['phone sideways 914x411']!,
    testScreenSizes['10-inch tablet 820x1180']!,
  ]) {
    testWidgets(
      'dark · ${size.width.toInt()}x${size.height.toInt()} · text ×2 · বাংলা',
      (tester) async {
        await openHome(
          tester,
          size,
          scale: 2,
          bengali: true,
          brightness: Brightness.dark,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
