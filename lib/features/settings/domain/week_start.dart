import 'settings_repository.dart';

/// The first day of the week the user prefers. Saturday unless they choose
/// otherwise, as weeks begin in Bangladesh.
abstract class WeekStart {
  static const String settingKey = 'week_start_day';

  /// Saturday, as `DateTime.weekday` (Monday 1 ... Sunday 7).
  static const int defaultDay = DateTime.saturday;

  /// The days in the order a user picks from, starting with Saturday.
  static const List<int> choices = [
    DateTime.saturday,
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  /// Reads the saved text. Anything missing or not a day (1 to 7) is the
  /// default, so a damaged setting never breaks a screen.
  static int parse(String? saved) {
    final day = int.tryParse(saved ?? '');
    return (day != null && day >= DateTime.monday && day <= DateTime.sunday)
        ? day
        : defaultDay;
  }
}

class WatchWeekStart {
  const WatchWeekStart(this._settings);
  final SettingsRepository _settings;

  Stream<int> call() =>
      _settings.watch(WeekStart.settingKey).map(WeekStart.parse);
}

class SetWeekStart {
  const SetWeekStart(this._settings);
  final SettingsRepository _settings;

  /// Saves [day] (1 Monday to 7 Sunday). Anything else is a mistake in the
  /// code, so it throws instead of saving.
  Future<void> call(int day) {
    if (day < DateTime.monday || day > DateTime.sunday) {
      throw ArgumentError.value(day, 'day', 'Must be 1 (Monday) to 7 (Sunday)');
    }
    return _settings.set(WeekStart.settingKey, '$day');
  }
}
