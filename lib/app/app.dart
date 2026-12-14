import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/layout/scale.dart';

import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';
import 'translations/app_translations.dart';

class LifeOSApp extends StatelessWidget {
  const LifeOSApp({super.key, this.initialRoute = AppRoutes.splash});

  /// The splash in the real app. Tests may start somewhere else.
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'LifeOS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      // Text: the phone's language if we have it (Bengali or English), else
      // English. A saved profile language replaces this later (F02).
      translations: AppTranslations(),
      locale: AppTranslations.deviceLocale(),
      fallbackLocale: AppTranslations.fallback,
      // Sizes follow the phone's width (and stop scaling on tablets).
      builder: (context, child) => AdaptiveScale(child: child!),
      initialRoute: initialRoute,
      getPages: AppPages.pages,
    );
  }
}
