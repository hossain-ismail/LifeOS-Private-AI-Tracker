import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/app/routes/app_routes.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/app/translations/strings.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';

void main() {
  tearDown(Get.reset);

  Future<void> openAppWithPhoneLanguage(
    WidgetTester tester,
    Locale phoneLocale,
  ) async {
    tester.platformDispatcher.localeTestValue = phoneLocale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const LifeOSApp(initialRoute: AppRoutes.shell));
    await tester.pump();
  }

  testWidgets('a Bengali phone starts the app in Bengali', (tester) async {
    await openAppWithPhoneLanguage(tester, const Locale('bn', 'BD'));

    expect(Get.locale?.languageCode, 'bn');
    expect(Strings.tabHome.text, 'হোম');
    expect(Strings.splashTagline.text, startsWith('আপনার অর্থ'));
  });

  testWidgets('an English phone starts the app in English', (tester) async {
    await openAppWithPhoneLanguage(tester, const Locale('en', 'US'));

    expect(Get.locale?.languageCode, 'en');
    expect(Strings.tabHome.text, 'Home');
  });

  testWidgets('a phone in another language gets English', (tester) async {
    await openAppWithPhoneLanguage(tester, const Locale('hi', 'IN'));

    expect(Get.locale?.languageCode, 'en');
    expect(Strings.tabHome.text, 'Home');
  });

  testWidgets('the language can be switched while the app is running', (
    tester,
  ) async {
    await openAppWithPhoneLanguage(tester, const Locale('en', 'US'));
    expect(Strings.moduleMoney.text, 'Money');

    // apply() finishes only after a frame is drawn, and in a test only we
    // draw frames, so start it, then pump.
    unawaited(AppTranslations.apply(AppLanguage.bengali));
    await tester.pump();
    expect(Strings.moduleMoney.text, 'অর্থ');

    unawaited(AppTranslations.apply(AppLanguage.english));
    await tester.pump();
    expect(Strings.moduleMoney.text, 'Money');
  });

  testWidgets('switching to the language already in use does nothing', (
    tester,
  ) async {
    await openAppWithPhoneLanguage(tester, const Locale('en', 'US'));

    // A real switch finishes only after a frame is drawn. We do not draw one
    // here, so if this finishes by itself it did not switch (and did not
    // redraw the app).
    var finished = false;
    unawaited(
      AppTranslations.apply(AppLanguage.english).then((_) => finished = true),
    );
    await tester.idle();

    expect(finished, isTrue);
    expect(Get.locale?.languageCode, 'en');
  });

  testWidgets('switching to a different language needs a drawn frame', (
    tester,
  ) async {
    await openAppWithPhoneLanguage(tester, const Locale('en', 'US'));

    var finished = false;
    unawaited(
      AppTranslations.apply(AppLanguage.bengali).then((_) => finished = true),
    );
    await tester.idle();
    expect(finished, isFalse, reason: 'it redraws the app first');

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(finished, isTrue);
    expect(Get.locale?.languageCode, 'bn');
  });

  testWidgets('a text with a @placeholder is filled in, in either language', (
    tester,
  ) async {
    await openAppWithPhoneLanguage(tester, const Locale('en', 'US'));
    expect(
      Strings.profileNameTooLong.withParams({'max': '50'}),
      'Name can be at most 50 characters.',
    );

    unawaited(AppTranslations.apply(AppLanguage.bengali));
    await tester.pump();
    expect(
      Strings.profileNameTooLong.withParams({'max': '50'}),
      'নাম সর্বোচ্চ 50 অক্ষরের হতে পারে।',
    );
  });
}
