import 'dart:convert';

import '../../../shared/time/user_clock.dart';

/// The steps counted on this phone, and what is needed to count the next ones.
///
/// The phone's sensor only says how many steps were taken since it restarted,
/// so the last reading is kept and the difference is what gets counted.
class StepLog {
  const StepLog({
    this.automatic = false,
    this.goal = defaultGoal,
    this.lastCounter,
    this.lastAt,
    this.days = const {},
    this.walkStartedAt,
    this.walkSteps = 0,
  });

  static const int defaultGoal = 8000;
  static const int minGoal = 500;
  static const int maxGoal = 100000;

  /// More than this between two readings is a fault, not walking.
  static const int maxDelta = 200000;

  static const int keptDays = 400;

  /// Count all the time, not only during a walk.
  final bool automatic;
  final int goal;

  /// The sensor's last number and when it was read; null before the first.
  final int? lastCounter;
  final DateTime? lastAt;

  /// "2026-12-13" to steps.
  final Map<String, int> days;

  /// Set while a walk the user started is running.
  final DateTime? walkStartedAt;
  final int walkSteps;

  bool get walking => walkStartedAt != null;
  bool get counting => automatic || walking;

  int on(CalendarDay day) => days['$day'] ?? 0;

  StepLog copyWith({
    bool? automatic,
    int? goal,
    Map<String, int>? days,
    int? walkSteps,
  }) => StepLog(
    automatic: automatic ?? this.automatic,
    goal: goal ?? this.goal,
    lastCounter: lastCounter,
    lastAt: lastAt,
    days: days ?? this.days,
    walkStartedAt: walkStartedAt,
    walkSteps: walkSteps ?? this.walkSteps,
  );

  StepLog _with({
    required bool automatic,
    required DateTime? walkStartedAt,
    required int walkSteps,
    required bool keepReading,
  }) => StepLog(
    automatic: automatic,
    goal: goal,
    lastCounter: keepReading ? lastCounter : null,
    lastAt: keepReading ? lastAt : null,
    days: days,
    walkStartedAt: walkStartedAt,
    walkSteps: walkSteps,
  );

  /// Turning counting on starts fresh: steps taken while it was off are never
  /// counted afterwards.
  StepLog withAutomatic(bool value) => _with(
    automatic: value,
    walkStartedAt: walkStartedAt,
    walkSteps: walkSteps,
    keepReading: counting && (value || walking),
  );

  StepLog startWalk(DateTime now) => _with(
    automatic: automatic,
    walkStartedAt: now,
    walkSteps: 0,
    keepReading: counting,
  );

  StepLog stopWalk() => _with(
    automatic: automatic,
    walkStartedAt: null,
    walkSteps: 0,
    keepReading: automatic,
  );

  /// The sensor says [counter] at [at] (UTC).
  StepLog reading(int counter, DateTime at, UserClock clock) {
    if (!counting) return this;
    final before = lastCounter;
    var delta = 0;
    if (before != null) {
      // A smaller number means the phone restarted and counts from zero.
      delta = counter >= before ? counter - before : counter;
      if (delta > maxDelta) delta = 0;
    }
    final added = delta == 0 ? days : _add(delta, lastAt ?? at, at, clock);
    return StepLog(
      automatic: automatic,
      goal: goal,
      lastCounter: counter,
      lastAt: at,
      days: added,
      walkStartedAt: walkStartedAt,
      walkSteps: walking ? walkSteps + delta : 0,
    );
  }

  /// Puts [delta] steps on the day they belong to. Between readings on
  /// different days nobody knows when they were walked, so they are shared out
  /// by the time each day had.
  Map<String, int> _add(int delta, DateTime from, DateTime to, UserClock c) {
    final result = {...days};
    void put(CalendarDay day, int steps) {
      if (steps > 0) result['$day'] = (result['$day'] ?? 0) + steps;
    }

    final last = c.dayOf(to);
    var day = c.dayOf(from);
    final total = to.difference(from).inSeconds;
    var left = delta;
    if (total > 0) {
      while (day.compareTo(last) < 0) {
        final start = c.startOfDay(day);
        final end = c.startOfDay(day.addDays(1));
        final seconds = end
            .difference(from.isAfter(start) ? from : start)
            .inSeconds;
        final share = delta * seconds ~/ total;
        put(day, share);
        left -= share;
        day = day.addDays(1);
      }
    }
    put(last, left);
    if (result.length > keptDays) {
      final old = result.keys.toList()..sort();
      for (final key in old.take(result.length - keptDays)) {
        result.remove(key);
      }
    }
    return result;
  }

  String toJson() => jsonEncode({
    'automatic': automatic,
    'goal': goal,
    'lastCounter': lastCounter,
    'lastAt': lastAt?.toIso8601String(),
    'days': days,
    'walkStartedAt': walkStartedAt?.toIso8601String(),
    'walkSteps': walkSteps,
  });

  /// Anything unreadable gives an empty log rather than a crash.
  static StepLog fromJson(String? text) {
    if (text == null) return const StepLog();
    try {
      final m = jsonDecode(text) as Map<String, Object?>;
      DateTime? time(Object? v) => v == null ? null : DateTime.parse('$v');
      return StepLog(
        automatic: m['automatic'] as bool,
        goal: m['goal'] as int,
        lastCounter: m['lastCounter'] as int?,
        lastAt: time(m['lastAt']),
        days: (m['days'] as Map<String, Object?>).map(
          (k, v) => MapEntry(k, v as int),
        ),
        walkStartedAt: time(m['walkStartedAt']),
        walkSteps: m['walkSteps'] as int,
      );
    } catch (_) {
      return const StepLog();
    }
  }
}
