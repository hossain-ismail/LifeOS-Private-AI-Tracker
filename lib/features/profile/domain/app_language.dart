/// Languages the app text is available in.
enum AppLanguage {
  english('en', 'English'),
  bengali('bn', 'বাংলা');

  const AppLanguage(this.code, this.nativeName);

  /// Stable text saved in the database. Never rename these.
  final String code;

  /// The language's own name, shown in the language picker.
  final String nativeName;

  static AppLanguage? fromCode(String code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }

  /// The language to start in, from the phone's language code (for example
  /// "bn" or "en"). Anything we do not translate falls back to English.
  static AppLanguage fromDeviceCode(String? deviceLanguageCode) =>
      fromCode(deviceLanguageCode ?? '') ?? english;
}
