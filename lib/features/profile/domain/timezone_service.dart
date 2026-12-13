/// Knows time zones. The domain depends on this interface only, so rules stay
/// testable and the time-zone package can be replaced.
abstract class TimezoneService {
  /// Zones the user can pick, sorted, as IANA ids such as "Asia/Dhaka".
  List<String> get ids;

  bool isValid(String id);

  /// The zone's offset from UTC at [utc]. Daylight saving is included, so the
  /// answer depends on the date. Throws [ArgumentError] for an unknown id.
  Duration offsetAt(String id, DateTime utc);
}

/// The zone new users start with.
const String defaultTimezoneId = 'Asia/Dhaka';

/// "GMT+6", "GMT+5:30", "GMT-3:30", or "GMT" for zero.
String formatGmtOffset(Duration offset) {
  final totalMinutes = offset.inMinutes;
  if (totalMinutes == 0) return 'GMT';
  final sign = totalMinutes < 0 ? '-' : '+';
  final absolute = totalMinutes.abs();
  final hours = absolute ~/ 60;
  final minutes = absolute % 60;
  final minutePart = minutes == 0
      ? ''
      : ':${minutes.toString().padLeft(2, '0')}';
  return 'GMT$sign$hours$minutePart';
}
