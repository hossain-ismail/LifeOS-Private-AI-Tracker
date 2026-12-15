import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/app_side_rail.dart';
import 'package:lifeos/features/time/presentation/time_form_page.dart';
import 'package:lifeos/features/time/presentation/time_tab.dart';

import 'package:lifeos/features/time/domain/learning_goal.dart';
import 'package:lifeos/features/time/presentation/time_reports_page.dart';

import '../features/finance/fakes.dart';
import '../features/time/fakes.dart';
import '../support/open_screen.dart';

/// The Time tab and the log form at every size, at normal and double text, in
/// both languages, light and dark. A layout overflow is an exception, so "no
/// exception" means it fits.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openTime(
    WidgetTester tester,
    Size size, {
    required double scale,
    required bool bengali,
    Brightness brightness = Brightness.light,
  }) async {
    await openScreen(
      tester,
      AppRoutes.shell,
      size: size,
      textScale: scale,
      phoneLocale: bengali
          ? const Locale('bn', 'BD')
          : const Locale('en', 'US'),
      brightness: brightness,
      timeEntries: FakeTimeRepository.sample(),
    );
    await settle(tester);
    final nav = find.byType(AppBottomBar).evaluate().isNotEmpty
        ? find.byType(AppBottomBar)
        : find.byType(AppSideRail);
    await tester.tap(
      find.descendant(of: nav, matching: find.text(bengali ? 'সময়' : 'Time')),
    );
    await settle(tester);
    expect(find.byType(TimeTab), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Time tab');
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
    // Scrolling stops as soon as the widget is built, maybe still off
    // screen: bring it fully into view.
    await tester.ensureVisible(target);
    // Let the scroll's own momentum finish, so positions are final.
    await settle(tester);
  }

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';

        testWidgets('Time tab · $label', (tester) async {
          await openTime(tester, size.value, scale: scale, bengali: bengali);

          // Every control a person taps is at least 48 high and wide.
          for (final name
              in bengali
                  ? ['আগের দিন', 'সময় লগ করুন']
                  : ['Previous day', 'Log time']) {
            final rect = tester.getRect(find.bySemanticsLabel(name).first);
            expect(rect.height, greaterThanOrEqualTo(47.9), reason: name);
            expect(rect.width, greaterThanOrEqualTo(47.9), reason: name);
          }

          // Another day, an empty day.
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'আগের দিন' : 'Previous day'),
          );
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'yesterday');
          for (var i = 0; i < 4; i++) {
            await tester.tap(
              find.bySemanticsLabel(bengali ? 'আগের দিন' : 'Previous day'),
            );
            await settle(tester);
          }
          expect(tester.takeException(), isNull, reason: 'empty day');
        });

        testWidgets('Log time · $label', (tester) async {
          await openTime(tester, size.value, scale: scale, bengali: bengali);
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'সময় লগ করুন' : 'Log time'),
          );
          await settle(tester);
          expect(find.byType(TimeFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'form');

          // Something typed, so the "= 1h 30m" line and a long error show.
          await tester.enterText(find.byType(TextField).first, '1.5h');
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'understood line');

          final save = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
          await scrollTo(tester, save);
          expect(
            (Offset.zero & size.value).contains(tester.getRect(save).center),
            isTrue,
            reason: 'Save is on the screen after scrolling',
          );
          await tester.tap(save);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'after save');
        });

        testWidgets('Change a line, with the questions · $label', (
          tester,
        ) async {
          await openTime(tester, size.value, scale: scale, bengali: bengali);
          await scrollTo(tester, find.text('Kotlin'));
          await tester.tap(find.text('Kotlin'));
          await settle(tester);
          expect(find.byType(TimeFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'edit form');

          // The delete question.
          await scrollTo(
            tester,
            find.text(bengali ? 'এন্ট্রি মুছুন' : 'Delete entry'),
          );
          await tester.tap(
            find.text(bengali ? 'এন্ট্রি মুছুন' : 'Delete entry'),
          );
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'delete dialog');
        });

        testWidgets('Time reports · $label', (tester) async {
          await openScreen(
            tester,
            AppRoutes.timeReports,
            size: size.value,
            textScale: scale,
            phoneLocale: bengali
                ? const Locale('bn', 'BD')
                : const Locale('en', 'US'),
            timeEntries: FakeTimeRepository.sample(),
            settings: FakeSettingsRepository()
              ..values[LearningGoal.settingKey] = '600',
          );
          await settle(tester);
          expect(find.byType(TimeReportsPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'reports');

          // The buttons a person taps are at least 48 high and wide.
          for (final name
              in bengali
                  ? ['আগের সপ্তাহ', 'পরের সপ্তাহ']
                  : ['Previous week', 'Next week']) {
            final rect = tester.getRect(find.bySemanticsLabel(name).first);
            expect(rect.height, greaterThanOrEqualTo(47.9), reason: name);
            expect(rect.width, greaterThanOrEqualTo(47.9), reason: name);
          }

          // Down to the goal, and its question.
          final goal = find.text(
            bengali ? 'সাপ্তাহিক শেখার লক্ষ্য' : 'Weekly learning goal',
          );
          await scrollTo(tester, goal);
          expect(tester.takeException(), isNull, reason: 'goal card');
          await tester.tap(goal);
          await settle(tester);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'goal dialog');
          await tester.enterText(find.byType(TextField).last, '999h');
          await tester.tap(find.byType(FilledButton).last);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'goal error');
          await tester.tap(find.byType(TextButton).last);
          await settle(tester);

          // An earlier week, then an empty one.
          await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
          await settle(tester);
          for (var i = 0; i < 3; i++) {
            await tester.tap(
              find.bySemanticsLabel(bengali ? 'আগের সপ্তাহ' : 'Previous week'),
            );
            await settle(tester);
            expect(tester.takeException(), isNull, reason: 'week back $i');
          }
        });

        testWidgets('The same-topic and 24-hour questions · $label', (
          tester,
        ) async {
          await openTime(tester, size.value, scale: scale, bengali: bengali);
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'সময় লগ করুন' : 'Log time'),
          );
          await settle(tester);
          await tester.enterText(find.byType(TextField).at(0), '20h');
          // Found by its hint: scrolling drops boxes that are off screen.
          final topic = find.byWidgetPredicate(
            (w) =>
                w is TextField &&
                w.decoration?.hintText ==
                    (bengali
                        ? 'কী নিয়ে (ঐচ্ছিক)'
                        : 'What it was about (optional)'),
          );
          await scrollTo(tester, topic);
          await tester.enterText(topic, 'Kotlin');
          final save = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
          await scrollTo(tester, save);
          await tester.tap(save);
          await settle(tester);
          // The same-topic question first.
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'merge dialog');
          // Every button can be reached, even on the smallest screen.
          final separate = find.text(bengali ? 'আলাদা রাখুন' : 'Keep separate');
          await tester.ensureVisible(separate);
          await tester.pump();
          await tester.tap(separate);
          await settle(tester);
          // Then the over-24-hours question.
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'over 24h dialog');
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
        await openTime(
          tester,
          size,
          scale: 2,
          bengali: true,
          brightness: Brightness.dark,
        );
        await tester.tap(find.bySemanticsLabel('সময় লগ করুন'));
        await settle(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
