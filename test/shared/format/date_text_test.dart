import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/shared/format/date_text.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../support/pump_app.dart';

void main() {
  tearDown(Get.reset);

  const today = CalendarDay(2026, 12, 13);

  Future<void> inLanguage(WidgetTester tester, String code) async {
    await pumpInApp(tester, const SizedBox(), locale: Locale(code));
    await tester.pump();
  }

  testWidgets('English month and day headings', (tester) async {
    await inLanguage(tester, 'en');
    const en = AppLanguage.english;
    expect(
      DateText.monthYear(const CalendarMonth(2026, 12), en),
      'December 2026',
    );
    expect(DateText.heading(today, today, en), 'Today');
    expect(DateText.heading(today.addDays(-1), today, en), 'Yesterday');
    expect(
      DateText.heading(const CalendarDay(2026, 12, 10), today, en),
      '10 December',
    );
    expect(
      DateText.heading(const CalendarDay(2025, 3, 5), today, en),
      '5 March 2025',
      reason: 'a different year shows the year',
    );
  });

  testWidgets('every month has a name in English and in Bengali', (
    tester,
  ) async {
    await inLanguage(tester, 'en');
    final english = [for (var m = 1; m <= 12; m++) DateText.monthName(m)];
    expect(english.toSet(), hasLength(12));
    expect(english.first, 'January');
    expect(english.last, 'December');

    Get.updateLocale(const Locale('bn'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final bengali = [for (var m = 1; m <= 12; m++) DateText.monthName(m)];
    expect(bengali.toSet(), hasLength(12));
    expect(bengali.first, 'জানুয়ারি');
    expect(bengali.last, 'ডিসেম্বর');
  });

  testWidgets('the date field says Today only for today', (tester) async {
    await inLanguage(tester, 'en');
    const en = AppLanguage.english;
    expect(DateText.field(today, today, en), 'Today, 13 December');
    expect(DateText.field(today.addDays(-3), today, en), '10 December');
  });

  testWidgets('Bengali: words and digits', (tester) async {
    await inLanguage(tester, 'bn');
    const bn = AppLanguage.bengali;
    expect(
      DateText.monthYear(const CalendarMonth(2026, 12), bn),
      'ডিসেম্বর ২০২৬',
    );
    expect(DateText.heading(today, today, bn), 'আজ');
    expect(DateText.heading(today.addDays(-1), today, bn), 'গতকাল');
    expect(
      DateText.heading(const CalendarDay(2026, 12, 10), today, bn),
      '১০ ডিসেম্বর',
    );
    expect(DateText.field(today, today, bn), 'আজ, ১৩ ডিসেম্বর');
  });
}
