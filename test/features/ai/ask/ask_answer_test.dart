import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifeos/app/edition.dart';
import 'package:lifeos/app/translations/app_translations.dart';
import 'package:lifeos/features/ai/ask/domain/ask_executor.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';
import 'package:lifeos/features/ai/ask/domain/ask_result.dart';
import 'package:lifeos/features/ai/ask/presentation/ask_answer.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/profile/domain/app_language.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/time/domain/default_activities.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

void main() {
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 13, 15),
  );
  DateTime noon(int m, int d) => DateTime.utc(2026, m, d, 6);
  var order = 0;
  final categories = [
    for (final c in DefaultCategories.all)
      Category(
        id: 'c-${c.key}',
        systemKey: c.key,
        name: null,
        type: c.type,
        iconKey: c.iconKey,
        colorValue: c.colorValue,
        archived: false,
        sortOrder: order++,
      ),
  ];
  final activities = [
    for (var i = 0; i < DefaultActivities.all.length; i++)
      ActivityCategory(
        id: 'k-${DefaultActivities.all[i].key}',
        systemKey: DefaultActivities.all[i].key,
        name: null,
        iconKey: 'x',
        colorValue: 0,
        archived: false,
        sortOrder: i,
      ),
  ];
  final accounts = [
    Account(
      id: 'a1',
      name: 'bKash',
      type: AccountType.mobile,
      currency: Currencies.bdt,
      openingBalanceMinor: 100000,
      archived: false,
      sortOrder: 0,
    ),
  ];
  var n = 0;
  Transaction tx(
    TransactionType t,
    String? cat,
    int minor,
    DateTime at, {
    String? note,
  }) => Transaction(
    id: 't${n++}',
    type: t,
    accountId: 'a1',
    categoryId: cat,
    amountMinor: minor,
    direction: null,
    occurredAt: at,
    note: note,
    transferGroupId: null,
    source: TransactionSource.manual,
    items: const [],
  );
  final data = AskData(
    transactions: [
      tx(TransactionType.expense, 'c-food', 25050, noon(12, 13), note: 'lunch'),
      tx(TransactionType.expense, 'c-groceries', 12000, noon(12, 12)),
      tx(TransactionType.expense, 'c-food', 30000, noon(11, 20)),
      tx(TransactionType.income, 'c-salary', 4500000, noon(12, 1)),
    ],
    accounts: accounts,
    categories: categories,
    timeEntries: [
      TimeEntry(
        id: 'e1',
        categoryId: 'k-learning',
        topic: 'Math',
        minutes: 150,
        day: const CalendarDay(2026, 12, 13),
        note: null,
      ),
      TimeEntry(
        id: 'e2',
        categoryId: 'k-work',
        topic: '',
        minutes: 480,
        day: const CalendarDay(2026, 12, 12),
        note: null,
      ),
    ],
    activities: activities,
    health: [
      BpRecord(
        id: 'b1',
        recordedAt: noon(12, 12),
        note: null,
        systolic: 128,
        diastolic: 82,
      ),
      GlucoseRecord(
        id: 'g1',
        recordedAt: noon(12, 11),
        note: null,
        valueX100: 720,
        unit: GlucoseUnit.mmol,
        context: GlucoseContext.fasting,
      ),
      MetricRecord(
        id: 'w1',
        recordedAt: noon(12, 1),
        note: null,
        metric: HealthKind.weight,
        valueX100: 7200,
      ),
      MetricRecord(
        id: 'w2',
        recordedAt: noon(12, 12),
        note: null,
        metric: HealthKind.weight,
        valueX100: 7050,
      ),
      SleepRecord(
        id: 's1',
        note: null,
        startAt: DateTime.utc(2026, 12, 12, 18),
        endAt: DateTime.utc(2026, 12, 13, 1),
      ),
      ExerciseRecord(
        id: 'x1',
        recordedAt: noon(12, 12),
        note: null,
        activity: Activity.walking,
        minutes: 40,
        intensity: Intensity.moderate,
        distanceX100: 350,
      ),
    ],
    clock: clock,
    weekStart: DateTime.saturday,
    currency: Currencies.bdt,
  );

  AskAnswer ask(AskQuery q, {AppLanguage language = AppLanguage.english}) =>
      AskAnswerFormatter(
        language: language,
        currency: Currencies.bdt,
        today: clock.today(),
        dayOf: clock.dayOf,
        categories: categories,
        activities: activities,
      ).format(AskExecutor(data).run(q));

  void useLocale(String code) {
    Get.testMode = true;
    Get.clearTranslations();
    Get.addTranslations(AppTranslations().keys);
    Get.updateLocale(Locale(code));
  }

  group('English', () {
    setUp(() => useLocale('en'));

    test('spending: the amount has the symbol, decimals only when needed', () {
      expect(
        ask(const AskQuery(tool: AskTool.expenseTotal, period: AskPeriod.today))
            .text,
        'You spent ৳250.50 today.',
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.expenseTotal,
            period: AskPeriod.yesterday,
          ),
        ).text,
        'You spent ৳120 yesterday.',
      );
    });
    test('spending on a category uses the category\'s own name', () {
      expect(
        ask(
          const AskQuery(
            tool: AskTool.expenseTotal,
            category: 'Food',
            period: AskPeriod.thisMonth,
          ),
        ).text,
        'You spent ৳250.50 on Food this month.',
      );
    });
    test('comparison line', () {
      final a = ask(
        const AskQuery(
          tool: AskTool.expenseTotal,
          category: 'Food',
          period: AskPeriod.thisMonth,
          compareTo: AskPeriod.lastMonth,
        ),
      );
      expect(a.lines.single, 'That is ৳49.50 less than last month (৳300).');
    });
    test('income, transfers and nothing recorded', () {
      expect(
        ask(const AskQuery(tool: AskTool.incomeTotal)).text,
        'You earned ৳45,000 this month.',
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.expenseTotal,
            period: AskPeriod.lastYear,
          ),
        ).text,
        'I found no records last year.',
      );
    });
    test('a name the user does not have', () {
      expect(
        ask(const AskQuery(tool: AskTool.expenseTotal, category: 'Travel'))
            .text,
        contains('“Travel”'),
      );
    });
    test('cash flow with the share of income spent', () {
      final a = ask(const AskQuery(tool: AskTool.cashflow));
      expect(
        a.text,
        'this month: income ৳45,000, spending ৳370.50, left ৳44,629.50.'
            .replaceFirst('this month', 'this month'),
      );
      expect(a.lines.single, 'You spent 1% of your income.');
    });
    test('breakdown lines add up to 100%', () {
      final a = ask(
        const AskQuery(
          tool: AskTool.expenseBreakdown,
          groupBy: AskGroup.category,
          period: AskPeriod.last30Days,
        ),
      );
      expect(a.text, 'Where your money went in the last 30 days:');
      final pct = a.lines
          .map((l) => int.parse(RegExp(r'\((\d+)%\)').firstMatch(l)![1]!))
          .fold(0, (x, y) => x + y);
      expect(pct, 100);
      expect(a.lines.first, startsWith('Food — '));
    });
    test('where the time went lists the topics under each activity', () {
      final b = ask(const AskQuery(tool: AskTool.timeBreakdown));
      expect(b.lines, [
        'Work — 8h (76%)',
        'Learning — 2h 30m (24%)',
        '   • Math — 2h 30m',
      ]);
    });
    test('time without a topic says so', () {
      const range = DayRange(
        CalendarDay(2026, 12, 1),
        CalendarDay(2026, 12, 31),
      );
      final a =
          AskAnswerFormatter(
            language: AppLanguage.english,
            currency: Currencies.bdt,
            today: clock.today(),
            dayOf: clock.dayOf,
            categories: categories,
            activities: activities,
          ).format(
            const BreakdownResult(
              query: AskQuery(tool: AskTool.timeBreakdown),
              range: range,
              isTime: true,
              rows: [
                BreakdownRow(
                  label: 'x',
                  value: 90,
                  parts: [
                    BreakdownRow(label: 'Math', value: 60),
                    BreakdownRow(label: '', value: 30),
                  ],
                ),
              ],
            ),
          );
      expect(a.lines.last, '   • No topic — 30m');
    });
    test('time answers', () {
      expect(
        ask(
          const AskQuery(
            tool: AskTool.timeTotal,
            category: 'Learning',
            period: AskPeriod.thisWeek,
          ),
        ).text,
        'You spent 2h 30m on Learning this week.',
      );
      expect(
        ask(
          const AskQuery(tool: AskTool.timeTotal, period: AskPeriod.thisMonth),
        ).text,
        'You tracked 10h 30m this month.',
      );
      final b = ask(
        const AskQuery(tool: AskTool.timeBreakdown, groupBy: AskGroup.category),
      );
      expect(b.text, startsWith('Where your time went'));
      expect(b.lines.first, startsWith('Work — 8h'));
    });
    test('health answers', () {
      expect(
        ask(
          const AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.bp,
            agg: AskAgg.latest,
            period: AskPeriod.allTime,
          ),
        ).text,
        'Your latest blood pressure was 128/82 mmHg (12 December).'.replaceAll(
          ' mmHg',
          '',
        ),
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.weight,
            agg: AskAgg.trend,
            period: AskPeriod.thisMonth,
          ),
        ).text,
        'Your weight went down by 1.50 this month (now 70.50 kg).',
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.sleepStats,
            period: AskPeriod.lastNight,
            agg: AskAgg.total,
          ),
        ).text,
        'You slept 7h last night.',
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.exerciseSummary,
            metric: AskMetric.duration,
            period: AskPeriod.last7Days,
          ),
        ).text,
        'You exercised for 40m on 1 days in the last 7 days and covered 3.50 km.',
      );
    });
    test('averages per day, week and month', () {
      expect(
        ask(
          const AskQuery(
            tool: AskTool.averageExpense,
            period: AskPeriod.thisMonth,
          ),
        ).text,
        startsWith('You spent '),
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.averageExpense,
            period: AskPeriod.thisMonth,
          ),
        ).text,
        contains('a day on average this month'),
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.averageExpense,
            period: AskPeriod.thisMonth,
            per: AskPer.week,
          ),
        ).text,
        contains('a week on average'),
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.averageTime,
            period: AskPeriod.thisMonth,
          ),
        ).text,
        contains('a day on average this month'),
      );
      expect(
        ask(
          const AskQuery(
            tool: AskTool.averageTime,
            period: AskPeriod.thisMonth,
            per: AskPer.month,
          ),
        ).text,
        contains('a month on average'),
      );
    });
    test('lists', () {
      final t = ask(
        const AskQuery(
          tool: AskTool.transactions,
          sort: AskSort.latest,
          limit: 2,
          period: AskPeriod.allTime,
        ),
      );
      expect(t.lines.first, '13 December · Food · ৳250.50 · lunch');
      expect(
        ask(const AskQuery(tool: AskTool.accountBalance)).lines.single,
        startsWith('bKash — '),
      );
    });
    test('what the app cannot answer', () {
      expect(
        ask(const AskQuery(tool: AskTool.unsupported)).text,
        startsWith("I can't answer that yet."),
      );
    });
    test('amounts carry the symbol, never the currency code', () {
      for (final t in [
        AskTool.expenseTotal,
        AskTool.incomeTotal,
        AskTool.cashflow,
      ]) {
        final s = ask(AskQuery(tool: t)).toString();
        expect(s, contains('৳'));
        expect(s, isNot(contains('BDT')));
      }
    });
  });

  group('Bangla', () {
    setUp(() => useLocale('bn'));
    final bn = AppLanguage.bengali;

    test('digits and words are Bangla', () {
      final a = ask(
        const AskQuery(tool: AskTool.expenseTotal, period: AskPeriod.today),
        language: bn,
      );
      expect(a.text, 'আজ আপনি ৳২৫০.৫০ খরচ করেছেন।');
      expect(RegExp('[0-9]').hasMatch(a.text), isFalse);
    });
    test('a category and a comparison', () {
      final a = ask(
        const AskQuery(
          tool: AskTool.expenseTotal,
          category: 'Food',
          period: AskPeriod.thisMonth,
          compareTo: AskPeriod.lastMonth,
        ),
        language: bn,
      );
      expect(a.text, startsWith('এই মাসে'));
      expect(a.text, contains('খাবার'));
      expect(a.lines.single, contains('কম'));
    });
    test('time and health read in Bangla with Bangla digits', () {
      final t = ask(
        const AskQuery(tool: AskTool.timeTotal, period: AskPeriod.thisMonth),
        language: bn,
      );
      expect(RegExp('[0-9]').hasMatch(t.text), isFalse);
      expect(t.text, contains('সময়'));
      final w = ask(
        const AskQuery(
          tool: AskTool.metricStats,
          metric: AskMetric.weight,
          agg: AskAgg.trend,
          period: AskPeriod.thisMonth,
        ),
        language: bn,
      );
      expect(w.text, contains('ওজন'));
      expect(w.text, contains('কমেছে'));
      expect(RegExp('[0-9]').hasMatch(w.text), isFalse);
    });
    test('nothing recorded and unsupported', () {
      expect(
        ask(
          const AskQuery(
            tool: AskTool.expenseTotal,
            period: AskPeriod.lastYear,
          ),
          language: bn,
        ).text,
        'গত বছর কোনো রেকর্ড পাইনি।',
      );
      expect(
        ask(const AskQuery(tool: AskTool.unsupported), language: bn).text,
        startsWith('এটার উত্তর'),
      );
    });
    test('every period has Bangla words', () {
      for (final p in [
        AskPeriod.today,
        AskPeriod.yesterday,
        AskPeriod.lastNight,
        AskPeriod.thisWeek,
        AskPeriod.lastWeek,
        AskPeriod.last7Days,
        AskPeriod.last30Days,
        AskPeriod.thisMonth,
        AskPeriod.lastMonth,
        AskPeriod.thisYear,
        AskPeriod.lastYear,
        AskPeriod.allTime,
        AskPeriod.lastDays(10),
        AskPeriod.onWeekday(5),
      ]) {
        final a = ask(
          AskQuery(tool: AskTool.expenseTotal, period: p),
          language: bn,
        );
        expect(RegExp('[ঀ-৿]').hasMatch(a.text), isTrue, reason: '$p');
        expect(a.text, isNot(contains('@')), reason: '$p');
      }
    });
  });

  test('periods in English are all filled in', () {
    useLocale('en');
    for (final p in [
      AskPeriod.lastDays(10),
      AskPeriod.onWeekday(5),
      AskPeriod.allTime,
    ]) {
      final a = ask(AskQuery(tool: AskTool.expenseTotal, period: p));
      expect(a.text, isNot(contains('@')), reason: '$p');
    }
    expect(
      ask(const AskQuery(tool: AskTool.expenseTotal, period: AskPeriod.allTime))
          .text,
      contains('so far'),
    );
  });

  group(
    'the "can\'t answer that" reply names only what the edition offers',
    () {
      setUp(() => useLocale('en'));
      tearDown(() => Edition.medical = true);

      const bp = AskQuery(tool: AskTool.metricStats, metric: AskMetric.bp);

      test(
        'the Play edition does not offer blood pressure, sugar or medicine',
        () {
          Edition.medical = false;
          final text = ask(bp).text;
          expect(text, contains("can't answer"));
          expect(text, isNot(contains('blood pressure')));
          expect(text, isNot(contains('sugar')));
          expect(text, contains('weight'));
        },
      );

      test('the full edition still lists blood pressure and sugar', () {
        expect(
          ask(const AskQuery(tool: AskTool.unsupported)).text,
          contains('blood pressure, sugar'),
        );
      });
    },
  );
}
