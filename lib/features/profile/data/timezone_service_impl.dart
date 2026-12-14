import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/timezone_service.dart';

/// Time zones from the `timezone` package (data for 1970 to 2037).
class TimezoneServiceImpl implements TimezoneService {
  TimezoneServiceImpl() {
    _ensureLoaded();
    _ids = _pickableIds();
    _idSet = _ids.toSet();
  }

  static bool _loaded = false;

  static void _ensureLoaded() {
    if (_loaded) return;
    tz_data.initializeTimeZones();
    _loaded = true;
  }

  // Area/City names only. The database also holds technical entries
  // ("Factory", "EST5EDT", many "Etc/...") that make no sense in a picker.
  static final _cityZone = RegExp(
    r'^(Africa|America|Antarctica|Asia|Atlantic|Australia|Europe|Indian|Pacific)/',
  );

  static List<String> _pickableIds() {
    final all = tz.timeZoneDatabase.locations.keys;
    final ids = [
      for (final id in all)
        if (_cityZone.hasMatch(id)) id,
      if (all.contains('Etc/UTC')) 'Etc/UTC',
    ]..sort();
    return List.unmodifiable(ids);
  }

  late final List<String> _ids;
  late final Set<String> _idSet;

  @override
  List<String> get ids => _ids;

  @override
  bool isValid(String id) => _idSet.contains(id);

  @override
  Duration offsetAt(String id, DateTime utc) {
    if (!isValid(id)) throw ArgumentError.value(id, 'id', 'Unknown time zone');
    return tz.TZDateTime.from(utc, tz.getLocation(id)).timeZoneOffset;
  }

  @override
  DateTime toWallClock(String id, DateTime utc) {
    if (!isValid(id)) throw ArgumentError.value(id, 'id', 'Unknown time zone');
    final local = tz.TZDateTime.from(utc, tz.getLocation(id));
    return DateTime.utc(
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
    );
  }

  @override
  DateTime fromWallClock(String id, DateTime wall) {
    if (!isValid(id)) throw ArgumentError.value(id, 'id', 'Unknown time zone');
    final local = tz.TZDateTime(
      tz.getLocation(id),
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
      wall.millisecond,
    );
    return local.toUtc();
  }
}
