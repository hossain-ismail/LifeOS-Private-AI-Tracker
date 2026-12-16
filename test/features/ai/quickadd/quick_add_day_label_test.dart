import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/features/ai/quickadd/presentation/quick_add_labels.dart';
import 'package:lifeos/shared/time/user_clock.dart';

/// The day on a card: words for the last week, the date before that.
void main() {
  const today = CalendarDay(2026, 12, 13);

  void use(String code) {
    Get.testMode = true;
    Get.clearTranslations();
    Get.addTranslations(AppTranslations().keys);
    Get.locale = Locale(code);
  }

  String day(int offset) => QuickAddLabels.day(offset, today);

  test('English', () {
    use('en');
    expect(day(0), 'Today');
    expect(day(-1), 'Yesterday');
    expect(day(-2), '2 days ago');
    expect(day(-7), '7 days ago');
    expect(day(-8), '5 December');
    expect(day(-373), '5 December 2025');
  });

  test('Bengali, with Bengali digits', () {
    use('bn');
    expect(day(-3), '৩ দিন আগে');
    expect(day(-8), '৫ ডিসেম্বর');
  });
}
