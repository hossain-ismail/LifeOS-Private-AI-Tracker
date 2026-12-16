import 'quick_add_item.dart';

/// "Last two days I worked 20 hours": one time record per day, the total
/// shared evenly (10 + 10). With "each" / "every day" / "daily" the amount is
/// per day and is not divided.
class DaySpread {
  const DaySpread._();

  static const int minDays = 2;
  static const int maxDays = 31;

  /// [item] on each of the last [days] days, today first. Returns [item]
  /// itself when there is nothing to spread: no range, not a time record, a
  /// range outside 2 to 31 days, or a total too small to give every day a
  /// minute.
  ///
  /// A remainder goes one minute each to the most recent days, so the parts
  /// always add up to the total the user said.
  static List<ProposedItem> apply(
    ProposedItem item, {
    required int? days,
    bool each = false,
  }) {
    final minutes = item.minutes;
    if (days == null ||
        days < minDays ||
        days > maxDays ||
        item.kind != QuickAddKind.time ||
        minutes == null) {
      return [item];
    }
    if (each) {
      return [for (var d = 0; d < days; d++) item.copyWith(dayOffset: -d)];
    }
    final base = minutes ~/ days;
    final extra = minutes % days;
    if (base == 0) return [item];
    return [
      for (var d = 0; d < days; d++)
        item.copyWith(dayOffset: -d, minutes: base + (d < extra ? 1 : 0)),
    ];
  }
}
