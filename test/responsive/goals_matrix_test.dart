import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/features/goals/presentation/goal_form_page.dart';
import 'package:lifeos/features/goals/presentation/goals_page.dart';

import '../features/finance/fakes.dart';
import '../features/goals/fakes.dart';
import '../features/health/fakes.dart';
import '../features/time/fakes.dart';
import '../support/open_screen.dart';

/// The Goals screens at every size, at normal and double text, in both
/// languages, light and dark. A layout overflow is an exception, so "no
/// exception" means it fits.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openGoals(
    WidgetTester tester,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    final accounts = FakeAccountRepository.sample();
    await openScreen(
      tester,
      AppRoutes.goals,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      goals: FakeGoalRepository.sample(),
      accounts: accounts,
      transactions: FakeTransactionRepository.sample(accounts),
      timeEntries: FakeTimeRepository.sample(),
      health: FakeHealthRepository.sample(),
    );
    await settle(tester);
    expect(find.byType(GoalsPage), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'goals');
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(target);
    await settle(tester);
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';

        testWidgets('Goals and the goal form · $label', (tester) async {
          await openGoals(tester, size.value, scale: scale, bengali: bengali);
          final add = tester.getRect(
            find
                .bySemanticsLabel(bengali ? 'লক্ষ্য যোগ করুন' : 'Add goal')
                .first,
          );
          expect(add.height, greaterThanOrEqualTo(47.9));
          expect(add.width, greaterThanOrEqualTo(47.9));
          await tester.drag(find.byType(ListView).last, const Offset(0, -4000));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'bottom');

          // The add form: empty, its errors, a time goal with categories.
          await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
          await settle(tester);
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'লক্ষ্য যোগ করুন' : 'Add goal'),
          );
          await settle(tester);
          expect(find.byType(GoalFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'form');
          await tester.tap(find.text(bengali ? 'সময় লগ করা' : 'Log time'));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'time goal');
          final save = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
          await scrollTo(tester, save);
          expect(
            (Offset.zero & size.value).contains(tester.getRect(save).center),
            isTrue,
            reason: 'Save is on the screen after scrolling',
          );
          await tester.tap(save);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'errors');
        });

        testWidgets('Change a goal and the delete question · $label', (
          tester,
        ) async {
          await openGoals(tester, size.value, scale: scale, bengali: bengali);
          await tester.tap(find.text(bengali ? 'প্রতিদিন' : 'Every day'));
          await settle(tester);
          expect(find.byType(GoalFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'edit form');
          final del = find.text(bengali ? 'লক্ষ্য মুছুন' : 'Delete goal');
          await scrollTo(tester, del);
          await tester.tap(del);
          await settle(tester);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'delete dialog');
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
        await openGoals(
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
