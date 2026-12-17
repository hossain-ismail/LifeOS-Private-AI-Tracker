import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/features/ai/ask/domain/ask_executor.dart';
import 'package:lifeos/features/ai/ask/domain/ask_parser.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';
import 'package:lifeos/features/ai/ask/domain/ask_result.dart';
import 'package:lifeos/features/ai/ask/presentation/ask_answer.dart';
import 'package:lifeos/features/health/domain/medicine.dart';
import 'package:lifeos/features/health/domain/medicine_rules.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

/// "Have I taken my medicine?", "What is my next dose?", "Which do I miss?"
void main() {
  final parser = AskParser(
    AskLexicon.parse(File('assets/ask/lexicon.json').readAsStringSync()),
  );
  // Thursday 10 December 2026, 18:00 in Dhaka.
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 10, 12),
  );
  const today = CalendarDay(2026, 12, 10);

  Medicine med(
    String id,
    String name,
    List<int> times, {
    String dose = '1 tablet',
    CalendarDay start = const CalendarDay(2026, 12, 1),
    CalendarDay? end,
  }) => Medicine(
    id: id,
    name: name,
    dose: dose,
    times: times,
    food: FoodRelation.any,
    startDay: start,
    endDay: end,
    remind: true,
  );
  DoseLog log(String id, CalendarDay day, int slot, DoseStatus s) => DoseLog(
    id: '$id-${day.day}-$slot',
    medicineId: id,
    day: day,
    slot: slot,
    status: s,
  );

  const morning = 8 * 60, afternoon = 14 * 60, night = 21 * 60;

  AskResult run(AskQuery q, List<Medicine> medicines, List<DoseLog> logs) =>
      AskExecutor(
        AskData(
          transactions: const [],
          accounts: const [],
          categories: const [],
          timeEntries: const [],
          activities: const [],
          health: const [],
          clock: clock,
          weekStart: DateTime.saturday,
          currency: Currencies.bdt,
          medicines: medicines,
          doseLogs: logs,
        ),
      ).run(q);
  AskQuery ask(String context, [AskPeriod p = AskPeriod.today]) =>
      AskQuery(tool: AskTool.medicationAdherence, period: p, context: context);

  group('the question', () {
    test('today, next, and regularity, in three languages', () {
      for (final (text, context) in [
        ('Which medicines are still left to take today?', 'today'),
        ('Have I taken my morning medicine?', 'today'),
        ('আজ কোন কোন ওষুধ বাকি আছে?', 'today'),
        ('সকালের ওষুধ খেয়েছি কি?', 'today'),
        ('When is my next medicine due?', 'next'),
        ('পরের ওষুধ কখন খেতে হবে?', 'next'),
      ]) {
        final q = parser.parse(text)!;
        expect(q.tool, AskTool.medicationAdherence, reason: text);
        expect(q.context, context, reason: text);
      }
      final miss = parser.parse('Which medicine do I miss the most?')!;
      expect(miss.tool, AskTool.medicationAdherence);
      expect(miss.context, isNull);
    });
    test('stock, refills and prices are not kept', () {
      for (final text in [
        'How many of my medicines are left?',
        'Which medicine is running out?',
        'amar oshudh koyta baki ase?',
        'When did I last buy medicine?',
        'How many Napa did I take this week?',
      ]) {
        expect(parser.parse(text)?.tool, AskTool.unsupported, reason: text);
      }
    });
  });

  group("today's doses", () {
    DoseLine one(MedicineDosesResult r, int slot) =>
        r.doses.firstWhere((d) => d.slot == slot);

    test('each dose is taken, skipped, missed, due or later', () {
      final r = run(
        ask('today'),
        [
          med('a', 'Napa', [morning, afternoon, 17 * 60, night]),
        ],
        [log('a', today, morning, DoseStatus.taken)],
      ) as MedicineDosesResult;
      expect(r.doses.map((d) => d.slot), [morning, afternoon, 17 * 60, night]);
      expect(one(r, morning).state, DoseState.taken);
      expect(one(r, afternoon).state, DoseState.missed);
      expect(one(r, 17 * 60).state, DoseState.due);
      expect(one(r, night).state, DoseState.upcoming);
    });
    test('a skipped dose is skipped, not missed', () {
      final r = run(
        ask('today'),
        [
          med('a', 'Napa', [morning]),
        ],
        [log('a', today, morning, DoseStatus.skipped)],
      ) as MedicineDosesResult;
      expect(r.doses.single.state, DoseState.skipped);
    });
    test('a medicine that ended or has not started is not planned', () {
      final r = run(ask('today'), [
        med('a', 'Old', [morning], end: const CalendarDay(2026, 12, 9)),
        med('b', 'New', [morning], start: const CalendarDay(2026, 12, 11)),
        med('c', 'Now', [morning]),
      ], const []) as MedicineDosesResult;
      expect(r.doses.map((d) => d.name), ['Now']);
    });
    test('yesterday\'s answers do not count for today', () {
      final r = run(
        ask('today'),
        [
          med('a', 'Napa', [morning]),
        ],
        [log('a', const CalendarDay(2026, 12, 9), morning, DoseStatus.taken)],
      ) as MedicineDosesResult;
      expect(r.doses.single.state, DoseState.missed);
    });
    test('no medicines at all gives an empty result', () {
      expect(
        (run(ask('today'), const [], const []) as MedicineDosesResult).doses,
        isEmpty,
      );
    });
  });

  group('the next dose', () {
    test('is the earliest dose still to come today', () {
      final r = run(ask('next'), [
        med('a', 'Napa', [morning, afternoon, 17 * 60, night]),
      ], const []) as MedicineDosesResult;
      // 17:00 is due now (inside the grace), so it is the next one to take.
      expect(r.doses.single.slot, 17 * 60);
      expect(r.next, isTrue);
    });
    test('skips doses already answered', () {
      final r = run(
        ask('next'),
        [
          med('a', 'Napa', [17 * 60, night]),
        ],
        [log('a', today, 17 * 60, DoseStatus.taken)],
      ) as MedicineDosesResult;
      expect(r.doses.single.slot, night);
    });
    test('after the last dose today it is tomorrow\'s first', () {
      final r = run(
        ask('next'),
        [
          med('a', 'Napa', [morning]),
        ],
        [log('a', today, morning, DoseStatus.taken)],
      ) as MedicineDosesResult;
      expect(r.doses.single.day, const CalendarDay(2026, 12, 11));
    });
    test('a medicine that ends today has no dose tomorrow', () {
      final r = run(
        ask('next'),
        [
          med('a', 'Napa', [morning], end: today),
        ],
        [log('a', today, morning, DoseStatus.taken)],
      ) as MedicineDosesResult;
      expect(r.doses, isEmpty);
    });
  });

  group('how regularly', () {
    const week = AskPeriod.last7Days;
    List<DoseLog> takenDays(String id, int slot, Iterable<int> days) => [
      for (final d in days)
        log(id, CalendarDay(2026, 12, d), slot, DoseStatus.taken),
    ];

    test('counts taken, skipped and missed in the period', () {
      // 4 to 10 December: 7 morning doses; 5 taken, 1 skipped, 1 missed.
      final r = run(
        const AskQuery(
          tool: AskTool.medicationAdherence,
          period: AskPeriod.last7Days,
        ),
        [
          med('a', 'Napa', [morning]),
        ],
        [
          ...takenDays('a', morning, [4, 5, 6, 7, 8]),
          log('a', const CalendarDay(2026, 12, 9), morning, DoseStatus.skipped),
        ],
      ) as MedicineAdherenceResult;
      expect(r.total.taken, 5);
      expect(r.total.skipped, 1);
      expect(r.total.missed, 1);
      expect(r.total.percent, 71);
    });
    test('the evening dose that is still to come is not counted as missed', () {
      final r = run(
        const AskQuery(
          tool: AskTool.medicationAdherence,
          period: AskPeriod.today,
        ),
        [
          med('a', 'Napa', [morning, night]),
        ],
        [log('a', today, morning, DoseStatus.taken)],
      ) as MedicineAdherenceResult;
      expect(r.total.counted, 1);
      expect(r.total.percent, 100);
    });
    test('the most missed medicine comes first', () {
      final r = run(
        const AskQuery(tool: AskTool.medicationAdherence, period: week),
        [
          med('a', 'Napa', [morning]),
          med('b', 'Seclo', [morning]),
        ],
        [
          ...takenDays('a', morning, [4, 5, 6, 7, 8, 9, 10]),
          ...takenDays('b', morning, [4, 5]),
        ],
      ) as MedicineAdherenceResult;
      expect(r.rows.map((m) => m.name), ['Seclo', 'Napa']);
      expect(r.rows.first.adherence.missed, 5);
    });
    test('an older medicine is counted from its own start', () {
      // Napa since the 3rd, Seclo only since the 9th: Napa still has doses
      // missed on the 4th to the 8th.
      final r = run(
        const AskQuery(tool: AskTool.medicationAdherence, period: week),
        [
          med('a', 'Napa', [morning], start: const CalendarDay(2026, 12, 3)),
          med('b', 'Seclo', [morning], start: const CalendarDay(2026, 12, 9)),
        ],
        const [],
      ) as MedicineAdherenceResult;
      expect(r.rows.firstWhere((m) => m.name == 'Napa').adherence.missed, 7);
      expect(r.total.missed, 9);
    });
    test('days before a medicine started are not missed doses', () {
      final r = run(
        const AskQuery(tool: AskTool.medicationAdherence, period: week),
        [
          med('a', 'Napa', [morning], start: const CalendarDay(2026, 12, 9)),
        ],
        [log('a', const CalendarDay(2026, 12, 9), morning, DoseStatus.taken)],
      ) as MedicineAdherenceResult;
      expect(r.total.counted, 2);
      expect(r.total.missed, 1);
    });
    test('nothing planned yet in the period is "no records"', () {
      final r = run(
        const AskQuery(
          tool: AskTool.medicationAdherence,
          period: AskPeriod.lastMonth,
        ),
        [
          med('a', 'Napa', [morning]),
        ],
        const [],
      );
      expect(r, isA<NoRecords>());
    });
  });

  group('the answer', () {
    setUp(() {
      Get.testMode = true;
      Get.clearTranslations();
      Get.addTranslations(AppTranslations().keys);
      Get.locale = const Locale('en');
    });
    String say(AskResult r, {AppLanguage language = AppLanguage.english}) =>
        AskAnswerFormatter(
          language: language,
          currency: Currencies.bdt,
          today: today,
          dayOf: (d) => today,
          categories: const [],
          activities: const [],
        ).format(r).toString();

    test("today's doses with times in AM/PM and a count", () {
      final t = say(
        run(
          ask('today'),
          [
            med('a', 'Napa', [morning, night]),
          ],
          [log('a', today, morning, DoseStatus.taken)],
        ),
      );
      expect(t, startsWith('Today: 1 of 2 doses taken.'));
      expect(t, contains('Napa (1 tablet) · 8:00 AM — Taken'));
      expect(t, contains('Napa (1 tablet) · 9:00 PM — Later'));
    });
    test('a dose without a written amount shows just the name', () {
      final t = say(
        run(ask('today'), [
          med('a', 'Napa', [morning], dose: ''),
        ], const []),
      );
      expect(t, contains('Napa · 8:00 AM'));
      expect(t, isNot(contains('()')));
    });
    test('the next dose', () {
      final t = say(
        run(ask('next'), [
          med('a', 'Napa', [night]),
        ], const []),
      );
      expect(t, startsWith('Your next dose:'));
      expect(t, contains('9:00 PM'));
    });
    test('the next dose tomorrow says so', () {
      final t = say(
        run(
          ask('next'),
          [
            med('a', 'Napa', [morning]),
          ],
          [log('a', today, morning, DoseStatus.taken)],
        ),
      );
      expect(t, startsWith('Nothing more today.'));
    });
    test('nothing to take, and no upcoming dose', () {
      expect(
        say(run(ask('today'), const [], const [])),
        'Nothing to take today.',
      );
      expect(
        say(run(ask('next'), const [], const [])),
        startsWith('You have no upcoming doses'),
      );
    });
    test('regularity says "in your records" and never gives advice', () {
      final t = say(
        run(
          const AskQuery(
            tool: AskTool.medicationAdherence,
            period: AskPeriod.last7Days,
          ),
          [
            med('a', 'Napa', [morning]),
            med('b', 'Seclo', [morning]),
          ],
          [log('a', today, morning, DoseStatus.taken)],
        ),
      );
      expect(t, contains('In your records'));
      expect(t, contains('Seclo — '));
      expect(t.toLowerCase(), isNot(contains('should')));
    });
    test('Bangla digits and words', () {
      Get.locale = const Locale('bn');
      final t = say(
        run(ask('today'), [
          med('a', 'Napa', [morning]),
        ], const []),
        language: AppLanguage.bengali,
      );
      expect(t, contains('৮:০০ AM'));
      expect(t, contains('আজ:'));
    });
  });
}
