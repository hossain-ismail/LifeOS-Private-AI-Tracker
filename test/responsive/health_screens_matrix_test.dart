import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/shell/app_bottom_bar.dart';
import 'package:lifeos/app/shell/app_side_rail.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/presentation/health_charts_page.dart';
import 'package:lifeos/features/health/presentation/health_form_page.dart';
import 'package:lifeos/features/health/presentation/health_tab.dart';

import 'package:lifeos/features/health/presentation/meal_form_page.dart';
import 'package:lifeos/features/health/presentation/medicine_form_page.dart';
import 'package:lifeos/features/health/presentation/medicines_page.dart';
import 'package:lifeos/features/health/presentation/meals_page.dart';

import '../features/health/fakes.dart';
import '../support/open_screen.dart';

/// The Health tab and the form for every kind of record, at every size, at
/// normal and double text, in both languages, light and dark. A layout
/// overflow is an exception, so "no exception" means it fits.
void main() {
  tearDown(Get.reset);

  Future<void> settle(WidgetTester tester) async =>
      tester.pumpAndSettle(const Duration(milliseconds: 100));

  Future<void> openHealth(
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
      health: FakeHealthRepository.sample(),
    );
    await settle(tester);
    final nav = find.byType(AppBottomBar).evaluate().isNotEmpty
        ? find.byType(AppBottomBar)
        : find.byType(AppSideRail);
    await tester.tap(
      find.descendant(
        of: nav,
        matching: find.text(bengali ? 'স্বাস্থ্য' : 'Health'),
      ),
    );
    await settle(tester);
    expect(find.byType(HealthTab), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Health tab');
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

  const kindsEn = [
    'Blood pressure',
    'Blood sugar',
    'Weight',
    'Heart rate',
    'Sleep',
    'Exercise',
    'Height',
  ];
  const kindsBn = [
    'রক্তচাপ',
    'রক্তে শর্করা',
    'ওজন',
    'হৃৎস্পন্দন',
    'ঘুম',
    'ব্যায়াম',
    'উচ্চতা',
  ];

  for (final size in testScreenSizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final bengali in [false, true]) {
        final label =
            '${size.key} · text ×$scale · ${bengali ? 'বাংলা' : 'English'}';

        testWidgets('Health tab · $label', (tester) async {
          await openHealth(tester, size.value, scale: scale, bengali: bengali);
          final add = tester.getRect(
            find
                .bySemanticsLabel(
                  bengali ? 'স্বাস্থ্য রেকর্ড যোগ করুন' : 'Add health record',
                )
                .first,
          );
          expect(add.height, greaterThanOrEqualTo(47.9));
          expect(add.width, greaterThanOrEqualTo(47.9));
          // All the way down the list.
          await scrollTo(
            tester,
            find.textContaining(bengali ? 'চিকিৎসা পরামর্শ' : 'medical advice'),
          );
          expect(tester.takeException(), isNull, reason: 'bottom of the tab');
        });

        testWidgets('Every form · $label', (tester) async {
          await openHealth(tester, size.value, scale: scale, bengali: bengali);
          final names = bengali ? kindsBn : kindsEn;
          for (final name in names) {
            await tester.tap(
              find.bySemanticsLabel(
                bengali ? 'স্বাস্থ্য রেকর্ড যোগ করুন' : 'Add health record',
              ),
            );
            await settle(tester);
            // The sheet scrolls on a small screen: bring the item into view.
            final item = find.descendant(
              of: find.byKey(const Key('option_row')),
              matching: find.text(name),
            );
            await tester.scrollUntilVisible(
              item,
              80,
              scrollable: find
                  .descendant(
                    of: find.byType(BottomSheet),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            await tester.ensureVisible(item);
            await settle(tester);
            await tester.tap(item);
            await settle(tester);
            expect(find.byType(HealthFormPage), findsOneWidget, reason: name);
            expect(tester.takeException(), isNull, reason: '$name form');

            final save = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
            await scrollTo(tester, save);
            expect(
              (Offset.zero & size.value).contains(tester.getRect(save).center),
              isTrue,
              reason: '$name: Save is on the screen after scrolling',
            );
            // Pressing Save on an empty form shows the error lines.
            await tester.tap(save);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '$name errors');
            Get.back<void>();
            await settle(tester);
          }
        });

        testWidgets('Health charts · $label', (tester) async {
          DateTime d(int day, [int h = 8]) => DateTime.utc(2026, 12, day, h);
          await openScreen(
            tester,
            AppRoutes.healthCharts,
            size: size.value,
            textScale: scale,
            phoneLocale: bengali
                ? const Locale('bn', 'BD')
                : const Locale('en', 'US'),
            health: FakeHealthRepository([
              for (var i = 1; i <= 12; i++)
                BpRecord(
                  id: 'b$i',
                  recordedAt: d(i),
                  note: null,
                  systolic: 110 + i,
                  diastolic: 70 + i ~/ 2,
                ),
              for (var i = 1; i <= 6; i++)
                GlucoseRecord(
                  id: 'g$i',
                  recordedAt: d(i * 2),
                  note: null,
                  valueX100: 9000 + i * 150,
                  unit: GlucoseUnit.mgdl,
                  context: GlucoseContext.fasting,
                ),
              MetricRecord(
                id: 'w1',
                recordedAt: d(3),
                note: null,
                metric: HealthKind.weight,
                valueX100: 7250,
              ),
            ]),
          );
          await settle(tester);
          expect(find.byType(HealthChartsPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'charts');

          final names = bengali
              ? ['রক্তে শর্করা', 'ওজন', 'হৃৎস্পন্দন', 'রক্তচাপ']
              : ['Blood sugar', 'Weight', 'Heart rate', 'Blood pressure'];
          for (final name in names) {
            await tester.tap(find.text(name).first);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: name);
          }
          for (final range
              in bengali
                  ? ['৭ দিন', '৯০ দিন', '১ বছর']
                  : ['7 days', '90 days', '1 year']) {
            await tester.tap(find.text(range));
            await settle(tester);
            expect(tester.takeException(), isNull, reason: range);
          }
          // Down to the numbers under the chart.
          await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'bottom');
        });

        testWidgets('Food log and meal form · $label', (tester) async {
          await openScreen(
            tester,
            AppRoutes.meals,
            size: size.value,
            textScale: scale,
            phoneLocale: bengali
                ? const Locale('bn', 'BD')
                : const Locale('en', 'US'),
            meals: FakeMealRepository.sample(),
          );
          await settle(tester);
          expect(find.byType(MealsPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'food log');
          final add = tester.getRect(
            find
                .bySemanticsLabel(bengali ? 'খাবার যোগ করুন' : 'Add meal')
                .first,
          );
          expect(add.height, greaterThanOrEqualTo(47.9));
          expect(add.width, greaterThanOrEqualTo(47.9));

          await tester.tap(
            find.bySemanticsLabel(bengali ? 'খাবার যোগ করুন' : 'Add meal'),
          );
          await settle(tester);
          expect(find.byType(MealFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'form');
          // Several foods, so the chips wrap.
          final box = find.byWidgetPredicate(
            (w) =>
                w is TextField &&
                w.decoration?.hintText ==
                    (bengali
                        ? 'খাবার খুঁজুন বা লিখুন'
                        : 'Search or type a food'),
          );
          for (final food
              in bengali
                  ? ['বিরিয়ানি', 'কোমল পানীয়', 'আচার']
                  : ['Biryani', 'Soft drink', 'Pickle']) {
            await scrollTo(tester, box);
            await tester.enterText(box, food.substring(0, 3));
            await tester.pump();
            final chip = find.widgetWithText(ActionChip, food).first;
            await scrollTo(tester, chip);
            await tester.tap(chip);
            await tester.pump();
          }
          await scrollTo(tester, box);
          await tester.enterText(box, 'Left-over curry from last night');
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'chips and suggestions',
          );
          final save = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
          await scrollTo(tester, save);
          expect(
            (Offset.zero & size.value).contains(tester.getRect(save).center),
            isTrue,
            reason: 'Save is on the screen after scrolling',
          );
          // An empty form shows its error.
          Get.back<void>();
          await settle(tester);
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'খাবার যোগ করুন' : 'Add meal'),
          );
          await settle(tester);
          final save2 = find.text(bengali ? 'সংরক্ষণ করুন' : 'Save');
          await scrollTo(tester, save2);
          await tester.tap(save2);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'errors');
        });

        testWidgets('Medicines and the medicine form · $label', (tester) async {
          await openScreen(
            tester,
            AppRoutes.medicines,
            size: size.value,
            textScale: scale,
            phoneLocale: bengali
                ? const Locale('bn', 'BD')
                : const Locale('en', 'US'),
            medicines: FakeMedicineRepository.sample(),
          );
          await settle(tester);
          expect(find.byType(MedicinesPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'medicines');
          final add = tester.getRect(
            find
                .bySemanticsLabel(bengali ? 'ওষুধ যোগ করুন' : 'Add medicine')
                .first,
          );
          expect(add.height, greaterThanOrEqualTo(47.9));
          expect(add.width, greaterThanOrEqualTo(47.9));
          // Down to the list, then answer a dose.
          await scrollTo(
            tester,
            find.text(bengali ? 'আমার ওষুধ' : 'My medicines'),
          );
          expect(tester.takeException(), isNull, reason: 'list');
          await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
          await settle(tester);
          await tester.tap(
            find
                .widgetWithText(FilledButton, bengali ? 'খেয়েছি' : 'Taken')
                .first,
          );
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'taken');

          // The form: empty, with its errors, and filled.
          await tester.tap(
            find.bySemanticsLabel(bengali ? 'ওষুধ যোগ করুন' : 'Add medicine'),
          );
          await settle(tester);
          expect(find.byType(MedicineFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'form');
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
          // Many times at once, so the chips wrap (back to the top first).
          await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
          await settle(tester);
          for (final label
              in bengali
                  ? ['সকাল', 'দুপুর', 'রাত']
                  : ['Morning', 'Noon', 'Night']) {
            final chip = find.textContaining(label);
            await scrollTo(tester, chip);
            await tester.tap(chip);
            await tester.pump();
          }
          expect(tester.takeException(), isNull, reason: 'chips');
        });

        testWidgets('Change a record and the delete question · $label', (
          tester,
        ) async {
          await openHealth(tester, size.value, scale: scale, bengali: bengali);
          await tester.tap(
            find
                .bySemanticsLabel(
                  RegExp(bengali ? '^রক্তচাপ: ' : '^Blood pressure: '),
                )
                .first,
          );
          await settle(tester);
          expect(find.byType(HealthFormPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'edit form');
          final del = find.text(bengali ? 'রেকর্ড মুছুন' : 'Delete record');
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
        await openHealth(
          tester,
          size,
          scale: 2,
          bengali: true,
          brightness: Brightness.dark,
        );
        await tester.tap(find.bySemanticsLabel('স্বাস্থ্য রেকর্ড যোগ করুন'));
        await settle(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
