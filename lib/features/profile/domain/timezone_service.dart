/// Knows time zones. The domain depends on this interface only, so rules stay
/// testable and the time-zone package can be replaced.
abstract class TimezoneService {
  /// Zones the user can pick, sorted, as IANA ids such as "Asia/Dhaka".
  List<String> get ids;

  bool isValid(String id);

  /// The zone's offset from UTC at [utc]. Daylight saving is included, so the
  /// answer depends on the date. Throws [ArgumentError] for an unknown id.
  Duration offsetAt(String id, DateTime utc);

  /// The clock on the wall of zone [id] at the moment [utc], as a DateTime
  /// flagged UTC whose year, month, day, hour... are the zone's. (The flag is
  /// only a way to keep the device's own zone out of it.)
  DateTime toWallClock(String id, DateTime utc);

  /// The real moment (UTC) at which the wall of zone [id] shows [wall]'s
  /// fields. If the wall time does not exist (the hour skipped when clocks go
  /// forward) the moment right after the gap is returned.
  DateTime fromWallClock(String id, DateTime wall);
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
