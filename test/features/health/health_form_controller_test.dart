import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/features/finance/presentation/user_context.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/health/domain/health_use_cases.dart';
import 'package:lifeos/features/health/presentation/health_form_controller.dart';
import 'package:lifeos/features/profile/domain/user_profile.dart';
import 'package:lifeos/features/settings/domain/week_start.dart';

import '../profile/fakes.dart';
import 'fakes.dart';

final now = DateTime.utc(2026, 12, 13, 10);

void main() {
  tearDown(Get.reset);

  HealthFormController make(
    HealthKind kind,
    FakeHealthRepository repo, {
    void Function()? onDone,
  }) {
    final context = UserContext(
      profile: Stream.value(UserProfile.defaults()),
      weekStart: Stream.value(WeekStart.defaultDay),
      zones: FakeTimezones(),
      now: () => now,
    )..onInit();
    return HealthFormController(
      kind: kind,
      addRecord: AddHealthRecord(repo, () => now),
      updateRecord: UpdateHealthRecord(repo, () => now),
      deleteRecord: DeleteHealthRecord(repo),
      context: context,
      onDone: onDone ?? () {},
    )..onInit();
  }

  test(
    'sleep with the same bed and wake time is refused, not read as 24h',
    () async {
      final repo = FakeHealthRepository();
      final c = make(HealthKind.sleep, repo);
      c.bedMinutes.value = 7 * 60;
      c.wakeMinutes.value = 7 * 60;
      await c.save();
      expect(c.errors['bed'], isNotNull);
      expect(repo.items, isEmpty);
    },
  );

  test('bed after midnight and waking later is the same day', () async {
    final repo = FakeHealthRepository();
    final c = make(HealthKind.sleep, repo);
    c.bedMinutes.value = 1 * 60; // 01:00
    c.wakeMinutes.value = 7 * 60;
    await c.save();
    final r = repo.items.single as SleepRecord;
    expect(r.minutes, 6 * 60);
    expect(r.startAt, DateTime.utc(2026, 12, 12, 19)); // 01:00 Dhaka 13th
  });

  test(
    'bed at 18:00 and waking at 07:00 is 13 hours, across midnight',
    () async {
      final repo = FakeHealthRepository();
      final c = make(HealthKind.sleep, repo);
      c.bedMinutes.value = 18 * 60;
      c.wakeMinutes.value = 7 * 60;
      await c.save();
      expect((repo.items.single as SleepRecord).minutes, 13 * 60);
    },
  );

  test('a time later today is refused as not yet come', () async {
    final repo = FakeHealthRepository();
    final c = make(HealthKind.weight, repo);
    c.field('value').text = '72';
    c.timeMinutes.value = 23 * 60; // now is 16:00 in Dhaka
    await c.save();
    expect(c.errors['time'], isNotNull);
    expect(repo.items, isEmpty);
  });

  test('an earlier time today is saved at that moment', () async {
    final repo = FakeHealthRepository();
    final c = make(HealthKind.weight, repo);
    c.field('value').text = '72';
    c.timeMinutes.value = 8 * 60 + 15;
    await c.save();
    expect(repo.items.single.recordedAt, DateTime.utc(2026, 12, 13, 2, 15));
  });

  test(
    'saving again after fixing a mistake is not blocked by the old error',
    () async {
      final repo = FakeHealthRepository();
      final c = make(HealthKind.bp, repo);
      await c.save();
      expect(c.errors, isNotEmpty);
      c.field('systolic').text = '118';
      c.field('diastolic').text = '76';
      await c.save();
      expect(c.errors, isEmpty);
      expect(repo.items, hasLength(1));
    },
  );

  test('done is called after a good save, not after a refused one', () async {
    var done = 0;
    final repo = FakeHealthRepository();
    final c = make(HealthKind.weight, repo, onDone: () => done++);
    await c.save();
    expect(done, 0);
    c.field('value').text = '72';
    await c.save();
    expect(done, 1);
  });
}
