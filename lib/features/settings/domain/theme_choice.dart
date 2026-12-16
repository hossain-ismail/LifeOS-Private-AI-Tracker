/// Light, dark, or whatever the phone is set to.
enum ThemeChoice {
  system,
  light,
  dark;

  static const String settingKey = 'app.theme';

  /// Anything not saved or not known follows the phone.
  static ThemeChoice parse(String? text) =>
      values.firstWhere((c) => c.name == text, orElse: () => system);
}
