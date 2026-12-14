import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../features/profile/domain/app_language.dart';
import 'strings.dart';

/// Registers every text from [Strings] with GetX, per language.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
    AppLanguage.english.code: {for (final s in Strings.all) s.key: s.en},
    AppLanguage.bengali.code: {for (final s in Strings.all) s.key: s.bn},
  };

  /// Used when a text is missing in the current language.
  static const Locale fallback = Locale('en');

  static Locale localeFor(AppLanguage language) => Locale(language.code);

  /// The language to start in: the phone's, if we have it, else English.
  static Locale deviceLocale() => localeFor(
    AppLanguage.fromDeviceCode(
      WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    ),
  );

  /// Switches the whole app to [language] at once.
  static Future<void> apply(AppLanguage language) {
    // Already in this language: do nothing. (Switching redraws the whole app.)
    if (Get.locale?.languageCode == language.code) return Future.value();
    return Get.updateLocale(localeFor(language));
  }
}
