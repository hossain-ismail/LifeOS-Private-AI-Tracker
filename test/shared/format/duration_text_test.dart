import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/time/domain/duration_parser.dart';
import 'package:lifeos/shared/format/duration_text.dart';

void main() {
  setUp(() {
    Get.addTranslations(AppTranslations().keys);
  });
  tearDown(Get.reset);

  String en(int m) {
    Get.updateLocale(const Locale('en', 'US'));
    return DurationText.format(m, AppLanguage.english);
  }

  String bn(int m) {
    Get.updateLocale(const Locale('bn', 'BD'));
    return DurationText.format(m, AppLanguage.bengali);
  }

  test('English is compact', () {
    expect(en(0), '0m');
    expect(en(1), '1m');
    expect(en(45), '45m');
    expect(en(60), '1h');
    expect(en(90), '1h 30m');
    expect(en(300), '5h');
    expect(en(1440), '24h');
    expect(en(1501), '25h 1m');
    expect(en(7 * 24 * 60 + 5), '168h 5m');
  });

  test('Bengali has digits and words', () {
    expect(bn(0), '০ মিনিট');
    expect(bn(45), '৪৫ মিনিট');
    expect(bn(60), '১ ঘণ্টা');
    expect(bn(90), '১ ঘণ্টা ৩০ মিনিট');
    expect(bn(750), '১২ ঘণ্টা ৩০ মিনিট');
  });

  test('a negative length shows as zero, never a minus', () {
    expect(en(-5), '0m');
  });

  test('what is shown is read back as the same length', () {
    for (final m in [1, 15, 45, 59, 60, 61, 90, 125, 300, 1439, 1440]) {
      expect(DurationParser.parse(en(m)).minutes, m, reason: 'English $m');
      expect(DurationParser.parse(bn(m)).minutes, m, reason: 'Bengali $m');
    }
  });
}
