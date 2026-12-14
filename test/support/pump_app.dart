import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/theme/app_theme.dart';
import 'package:lifeos/app/translations/app_translations.dart';

/// Shows [home] inside an app with the real theme and translations, for
/// testing one widget without the splash and routes.
Future<void> pumpInApp(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('en'),
}) {
  return tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: AppTranslations.fallback,
      home: Scaffold(body: home),
    ),
  );
}
