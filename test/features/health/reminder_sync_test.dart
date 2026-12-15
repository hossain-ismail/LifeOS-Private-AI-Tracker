import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/reminder_sync.dart';
import 'package:lifeos/features/health/domain/reminders.dart';
import 'package:lifeos/shared/time/user_clock.dart';

class FakeScheduler implements ReminderScheduler {
  final List<List<Reminder>> calls = [];

  /// When set, `replaceAll` waits for it (a slow phone).
  Completer<void>? hold;
  bool allowed = true;
  bool fail = false;
  int asked = 0;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return allowed;
  }

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    if (fail) throw StateError('refused');
    final wait = hold;
    if (wait != null) await wait.future;
    calls.add(reminders);
  }
}

const today = CalendarDay(2026, 12, 13);

Medicine med(String id, {List<int> times = const [480], bool remind = true}) =>
    Medicine(
      id: id,
      name: 'Med $id',
      dose: '',
      times: times,
      food: FoodRelation.any,
      startDay: today,
      endDay: null,
      remind: remind,
    );

Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late StreamController<List<Medicine>> medicines;
  late FakeScheduler scheduler;
  late ReminderSync sync;
  var language = 'en';

  setUp(() {
    language = 'en';
    medicines = StreamController<List<Medicine>>.broadcast();
    scheduler = FakeScheduler();
    sync = ReminderSync(
      medicines: medicines.stream,
      scheduler: scheduler,
      today: () => today,
      title: () => language == 'en' ? 'Medicine time' : 'ওষুধের সময়',
      body: (m) => m.name,
    )..start();
  });
  tearDown(() async {
    await sync.stop();
    await medicines.close();
  });

  test('a new medicine is planned at once', () async {
    medicines.add([
      med('a', times: const [480, 1260]),
    ]);
    await pump();
    expect(scheduler.calls, hasLength(1));
    expect(scheduler.calls.single.map((r) => r.minutesOfDay), [480, 1260]);
  });

  test('a change replaces the plan; no change is not sent again', () async {
    medicines.add([med('a')]);
    await pump();
    medicines.add([med('a')]);
    await pump();
    expect(scheduler.calls, hasLength(1), reason: 'same plan, nothing to do');
    medicines.add([
      med('a'),
      med('b', times: const [780]),
    ]);
    await pump();
    expect(scheduler.calls, hasLength(2));
    expect(scheduler.calls.last, hasLength(2));
  });

  test('removing the last medicine clears every reminder', () async {
    medicines.add([med('a')]);
    await pump();
    medicines.add(const []);
    await pump();
    expect(scheduler.calls.last, isEmpty);
  });

  test('turning reminders off clears them', () async {
    medicines.add([med('a')]);
    await pump();
    medicines.add([med('a', remind: false)]);
    await pump();
    expect(scheduler.calls.last, isEmpty);
  });

  test('a new language re-words the reminders when asked to', () async {
    medicines.add([med('a')]);
    await pump();
    expect(scheduler.calls.last.single.title, 'Medicine time');
    language = 'bn';
    await sync.resync();
    expect(scheduler.calls, hasLength(2));
    expect(scheduler.calls.last.single.title, 'ওষুধের সময়');
  });

  test('force sends the plan again (after permission is given)', () async {
    medicines.add([med('a')]);
    await pump();
    await sync.resync(force: true);
    expect(scheduler.calls, hasLength(2));
  });

  test('a refusal does not crash, and the next change tries again', () async {
    scheduler.fail = true;
    medicines.add([med('a')]);
    await pump();
    expect(scheduler.calls, isEmpty);
    scheduler.fail = false;
    medicines.add([med('a')]);
    await pump();
    expect(scheduler.calls, hasLength(1), reason: 'the same plan is retried');
  });

  test('changes that arrive together end with the latest plan', () async {
    for (var i = 0; i < 5; i++) {
      medicines.add([
        med('a', times: [400 + i]),
      ]);
    }
    await pump();
    await pump();
    expect(scheduler.calls.last.single.minutesOfDay, 404);
  });

  test(
    'a change that arrives while the phone is busy is planned after',
    () async {
      scheduler.hold = Completer<void>();
      medicines.add([
        med('a', times: const [400]),
      ]);
      await pump();
      medicines.add([
        med('a', times: const [500]),
      ]); // arrives during the first
      await pump();
      scheduler.hold!.complete();
      scheduler.hold = null;
      await pump();
      await pump();
      expect(scheduler.calls.last.single.minutesOfDay, 500);
    },
  );

  test('stopped, it listens no more', () async {
    await sync.stop();
    medicines.add([med('a')]);
    await pump();
    expect(scheduler.calls, isEmpty);
  });
}
