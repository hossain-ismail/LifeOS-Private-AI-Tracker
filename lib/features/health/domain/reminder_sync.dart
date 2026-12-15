import 'dart:async';

import '../../../shared/time/user_clock.dart';
import 'medicine.dart';
import 'reminders.dart';

/// Keeps the phone's reminders the same as the medicine list: whenever the
/// medicines change (or [resync] is called, for a new day or language) the
/// plan is worked out again and sent to the phone, unless it did not change.
class ReminderSync {
  ReminderSync({
    required Stream<List<Medicine>> medicines,
    required ReminderScheduler scheduler,
    required CalendarDay Function() today,
    required String Function() title,
    required String Function(Medicine) body,
  }) : _medicines = medicines,
       _scheduler = scheduler,
       _today = today,
       _title = title,
       _body = body;

  final Stream<List<Medicine>> _medicines;
  final ReminderScheduler _scheduler;
  final CalendarDay Function() _today;
  final String Function() _title;
  final String Function(Medicine) _body;

  StreamSubscription<List<Medicine>>? _subscription;
  List<Medicine> _latest = const [];
  List<Reminder>? _planned;
  bool _busy = false;
  bool _again = false;
  bool _forceNext = false;

  void start() {
    _subscription ??= _medicines.listen((list) {
      _latest = list;
      unawaited(resync());
    });
  }

  /// Stops listening. Does not wait for the stream to finish closing, which
  /// some streams never report.
  void stop() {
    final sub = _subscription;
    _subscription = null;
    if (sub != null) unawaited(sub.cancel());
  }

  /// Plans again from the latest medicines. [force] sends the plan even when
  /// it is the same as the last one (after permission was just given).
  Future<void> resync({bool force = false}) async {
    // A request that arrives while the phone is busy is remembered, force
    // included, and done as soon as the current one ends.
    if (force) _forceNext = true;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        final forced = _forceNext;
        _forceNext = false;
        final plan = ReminderPlan.build(
          _latest,
          _today(),
          title: _title,
          body: _body,
        );
        if (!forced && _planned != null && _listEquals(plan, _planned!)) {
          continue;
        }
        try {
          await _scheduler.replaceAll(plan);
          _planned = plan;
        } catch (_) {
          // The phone refused (no permission, a hiccup): try again on the
          // next change rather than crash the app.
          _planned = null;
        }
      } while (_again);
    } finally {
      _busy = false;
    }
  }

  static bool _listEquals(List<Reminder> a, List<Reminder> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
