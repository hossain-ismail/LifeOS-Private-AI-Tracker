/// Small named settings (a week's first day, ...), kept on the phone.
abstract class SettingsRepository {
  /// The saved text for [key], or null when never saved.
  Future<String?> get(String key);

  /// Emits the saved text now and after every change.
  Stream<String?> watch(String key);

  /// Saves [value] under [key], replacing what was there.
  Future<void> set(String key, String value);
}
