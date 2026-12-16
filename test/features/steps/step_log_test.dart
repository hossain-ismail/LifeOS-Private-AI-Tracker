import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/steps/domain/step_log.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import 'package:lifeos/features/profile/data/timezone_service_impl.dart';

void main() {
  late UserClock clock;
  const today = CalendarDay(2026, 12, 13);
  // 16:00 in Dhaka on the 13th.
  final now = DateTime.utc(2026, 12, 13, 10);
  Duration min(int m) => Duration(minutes: m);

  setUpAll(() => clock = UserClock(TimezoneServiceImpl(), 'Asia/Dhaka'));

  const on = StepLog(automatic: true);

  test('the first reading is only the starting point', () {
    final log = on.reading(5000, now, clock);
    expect(log.on(today), 0);
    expect(log.lastCounter, 5000);
  });

  test('later readings count the difference', () {
    final log = on
        .reading(5000, now, clock)
        .reading(5100, now.add(min(1)), clock)
        .reading(5250, now.add(min(2)), clock);
    expect(log.on(today), 250);
  });

  test('a smaller number means the phone restarted', () {
    final log = on
        .reading(5000, now, clock)
        .reading(40, now.add(min(5)), clock);
    expect(log.on(today), 40);
  });

  test('an unbelievable jump is not counted', () {
    final log = on
        .reading(0, now, clock)
        .reading(StepLog.maxDelta + 1, now.add(min(5)), clock);
    expect(log.on(today), 0);
    final most = on
        .reading(0, now, clock)
        .reading(StepLog.maxDelta, now.add(min(5)), clock);
    expect(most.on(today), StepLog.maxDelta);
  });

  test('nothing is counted while off', () {
    final log = const StepLog()
        .reading(5000, now, clock)
        .reading(5100, now.add(min(1)), clock);
    expect(log.on(today), 0);
    expect(log.lastCounter, isNull);
  });

  test('steps taken while off are never counted afterwards', () {
    final log = on
        .reading(1000, now, clock)
        .withAutomatic(false)
        .withAutomatic(true)
        .reading(9000, now.add(min(60)), clock);
    expect(log.on(today), 0);
  });

  test('over midnight the steps are shared by the time each day had', () {
    // 18:00 UTC is midnight in Dhaka: one hour before it and three after.
    final log = on
        .reading(0, DateTime.utc(2026, 12, 12, 17), clock)
        .reading(400, DateTime.utc(2026, 12, 12, 21), clock);
    expect(log.on(today.addDays(-1)), 100);
    expect(log.on(today), 300);
  });

  test('over several days nothing is lost', () {
    final log = on
        .reading(0, now.subtract(const Duration(days: 3)), clock)
        .reading(1000, now, clock);
    expect(log.days.values.reduce((a, b) => a + b), 1000);
    expect(log.days.length, 4);
  });

  test('only so many days are kept, the newest ones', () {
    var log = StepLog(
      automatic: true,
      days: {
        for (var i = 1; i <= StepLog.keptDays; i++) '${today.addDays(-i)}': 1,
      },
    );
    log = log.reading(0, now, clock).reading(10, now.add(min(1)), clock);
    expect(log.days.length, StepLog.keptDays);
    expect(log.on(today), 10);
    expect(log.on(today.addDays(-StepLog.keptDays)), 0);
  });

  test('a walk counts its own steps, and the day gets them too', () {
    final log = const StepLog()
        .startWalk(now)
        .reading(100, now, clock)
        .reading(160, now.add(min(1)), clock);
    expect((log.walkSteps, log.on(today)), (60, 60));
    final done = log.stopWalk();
    expect((done.walking, done.walkSteps, done.on(today)), (false, 0, 60));
    expect(done.lastCounter, isNull, reason: 'counting stopped');
  });

  test('a new walk starts from zero, and keeps the automatic reading', () {
    final log = on
        .reading(100, now, clock)
        .startWalk(now)
        .reading(130, now.add(min(1)), clock);
    expect(log.walkSteps, 30);
    expect(log.stopWalk().lastCounter, 130);
    expect(log.withAutomatic(false).lastCounter, 130, reason: 'still walking');
  });

  test('saved and read back', () {
    final log = on
        .copyWith(goal: 6000)
        .startWalk(now)
        .reading(100, now, clock)
        .reading(160, now.add(min(1)), clock);
    final back = StepLog.fromJson(log.toJson());
    expect(back.toJson(), log.toJson());
    expect(back.on(today), 60);
  });

  test('rubbish gives an empty log', () {
    for (final text in [null, '', 'x', '[]', '{"goal":1}']) {
      expect(StepLog.fromJson(text).goal, StepLog.defaultGoal);
    }
  });
}
