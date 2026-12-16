import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/features/ai/ask/domain/ask_executor.dart';
import 'package:lifeos/features/ai/ask/domain/ask_period.dart';
import 'package:lifeos/features/ai/ask/domain/ask_query.dart';
import 'package:lifeos/features/ai/ask/domain/ask_result.dart';
import 'package:lifeos/features/finance/domain/account.dart';
import 'package:lifeos/features/finance/domain/account_type.dart';
import 'package:lifeos/features/finance/domain/category.dart';
import 'package:lifeos/features/finance/domain/default_categories.dart';
import 'package:lifeos/features/finance/domain/transaction.dart';
import 'package:lifeos/features/finance/domain/transaction_type.dart';
import 'package:lifeos/features/health/domain/health_record.dart';
import 'package:lifeos/features/profile/domain/currency.dart';
import 'package:lifeos/features/time/domain/default_activities.dart';
import 'package:lifeos/features/time/domain/time_entry.dart';
import 'package:lifeos/shared/time/user_clock.dart';

import '../../profile/fakes.dart';

void main() {
  // Sunday 13 December 2026, 21:00 in Dhaka.
  final clock = UserClock(
    FakeTimezones(),
    'Asia/Dhaka',
    now: () => DateTime.utc(2026, 12, 13, 15),
  );
  DateTime noon(int m, int d) => DateTime.utc(2026, m, d, 6); // 12:00 in Dhaka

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
    Account(
      id: 'a2',
      name: 'Wallet',
      type: AccountType.cash,
      currency: Currencies.bdt,
      openingBalanceMinor: 5000,
      archived: false,
      sortOrder: 1,
    ),
    Account(
      id: 'a3',
      name: 'Old',
      type: AccountType.bank,
      currency: Currencies.bdt,
      openingBalanceMinor: 9,
      archived: true,
      sortOrder: 2,
    ),
  ];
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
    const Category(
      id: 'own-coffee',
      systemKey: null,
      name: 'Coffee',
      type: CategoryType.expense,
      iconKey: 'x',
      colorValue: 0,
      archived: false,
      sortOrder: 99,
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

  var n = 0;
  Transaction tx(
    TransactionType type,
    String account,
    String? cat,
    int minor,
    DateTime at, {
    TransferDirection? dir,
  }) => Transaction(
    id: 't${n++}',
    type: type,
    accountId: account,
    categoryId: cat,
    amountMinor: minor,
    direction: dir,
    occurredAt: at,
    note: null,
    transferGroupId: dir == null ? null : 'g',
    source: TransactionSource.manual,
    items: const [],
  );
  final transactions = [
    tx(TransactionType.expense, 'a1', 'c-food', 25000, noon(12, 13)),
    tx(TransactionType.expense, 'a2', 'c-groceries', 12000, noon(12, 12)),
    tx(TransactionType.expense, 'a1', 'c-food', 8000, noon(12, 10)),
    tx(TransactionType.expense, 'a1', 'own-coffee', 1500, noon(12, 13)),
    tx(TransactionType.expense, 'a1', 'c-food', 30000, noon(11, 20)),
    tx(TransactionType.income, 'a1', 'c-salary', 4500000, noon(12, 1)),
    tx(TransactionType.income, 'a1', 'c-salary', 4000000, noon(11, 1)),
    tx(
      TransactionType.transfer,
      'a1',
      null,
      100000,
      noon(12, 5),
      dir: TransferDirection.outgoing,
    ),
    tx(
      TransactionType.transfer,
      'a2',
      null,
      100000,
      noon(12, 5),
      dir: TransferDirection.incoming,
    ),
  ];

  TimeEntry te(String cat, int min, int m, int d, {String topic = ''}) =>
      TimeEntry(
        id: 'e${n++}',
        categoryId: cat,
        topic: topic,
        minutes: min,
        day: CalendarDay(2026, m, d),
        note: null,
      );
  final entries = [
    te('k-learning', 120, 12, 13, topic: 'Math'),
    te('k-work', 480, 12, 13),
    te('k-work', 60, 12, 11), // a Friday
    te('k-learning', 90, 12, 8, topic: 'Math'),
    te('k-learning', 200, 11, 20, topic: 'Art'),
  ];

  final health = <HealthRecord>[
    BpRecord(
      id: 'b1',
      recordedAt: noon(12, 8),
      note: null,
      systolic: 130,
      diastolic: 85,
    ),
    BpRecord(
      id: 'b2',
      recordedAt: noon(12, 10),
      note: null,
      systolic: 120,
      diastolic: 80,
      pulse: 70,
    ),
    BpRecord(
      id: 'b3',
      recordedAt: noon(12, 12),
      note: null,
      systolic: 140,
      diastolic: 90,
    ),
    GlucoseRecord(
      id: 'g1',
      recordedAt: noon(12, 9),
      note: null,
      valueX100: 600,
      unit: GlucoseUnit.mmol,
      context: GlucoseContext.fasting,
    ),
    GlucoseRecord(
      id: 'g2',
      recordedAt: noon(12, 11),
      note: null,
      valueX100: 720,
      unit: GlucoseUnit.mmol,
      context: GlucoseContext.postMeal,
    ),
    GlucoseRecord(
      id: 'g3',
      recordedAt: noon(12, 12),
      note: null,
      valueX100: 12600,
      unit: GlucoseUnit.mgdl,
      context: GlucoseContext.random,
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
      startAt: DateTime.utc(2026, 12, 11, 18),
      endAt: DateTime.utc(2026, 12, 12, 1),
    ),
    SleepRecord(
      id: 's2',
      note: null,
      startAt: DateTime.utc(2026, 12, 12, 19),
      endAt: DateTime.utc(2026, 12, 13, 0, 30),
    ),
    ExerciseRecord(
      id: 'x1',
      recordedAt: noon(12, 12),
      note: null,
      activity: Activity.walking,
      minutes: 40,
      intensity: Intensity.moderate,
      distanceX100: 300,
    ),
    ExerciseRecord(
      id: 'x2',
      recordedAt: noon(12, 12),
      note: null,
      activity: Activity.gym,
      minutes: 30,
      intensity: Intensity.moderate,
    ),
    ExerciseRecord(
      id: 'x3',
      recordedAt: noon(12, 8),
      note: null,
      activity: Activity.walking,
      minutes: 20,
      intensity: Intensity.light,
      distanceX100: 150,
    ),
  ];

  AskData data({List<Transaction>? t, List<HealthRecord>? h}) => AskData(
    transactions: t ?? transactions,
    accounts: accounts,
    categories: categories,
    timeEntries: entries,
    activities: activities,
    health: h ?? health,
    clock: clock,
    weekStart: DateTime.saturday,
    currency: Currencies.bdt,
  );
  AskResult run(AskQuery q, {AskData? d}) => AskExecutor(d ?? data()).run(q);
  T as<T extends AskResult>(AskResult r) => r as T;

  group('expenses and income', () {
    test('this month: everything from 1 December', () {
      final r = as<MoneyTotal>(
        run(
          const AskQuery(
            tool: AskTool.expenseTotal,
            period: AskPeriod.thisMonth,
          ),
        ),
      );
      expect([r.amountMinor, r.count], [25000 + 12000 + 8000 + 1500, 4]);
    });
    test('today and yesterday', () {
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(tool: AskTool.expenseTotal, period: AskPeriod.today),
          ),
        ).amountMinor,
        26500,
      );
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(
              tool: AskTool.expenseTotal,
              period: AskPeriod.yesterday,
            ),
          ),
        ).amountMinor,
        12000,
      );
    });
    test('last month', () {
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(
              tool: AskTool.expenseTotal,
              period: AskPeriod.lastMonth,
            ),
          ),
        ).amountMinor,
        30000,
      );
    });
    test('a built-in category by name, and the user\'s own', () {
      expect(
        as<MoneyTotal>(
          run(const AskQuery(tool: AskTool.expenseTotal, category: 'Food')),
        ).amountMinor,
        33000,
      );
      expect(
        as<MoneyTotal>(
          run(const AskQuery(tool: AskTool.expenseTotal, category: 'Coffee')),
        ).amountMinor,
        1500,
      );
      expect(
        as<MoneyTotal>(
          run(const AskQuery(tool: AskTool.expenseTotal, category: 'coffee')),
        ).amountMinor,
        1500,
      );
    });
    test('an account', () {
      expect(
        as<MoneyTotal>(
          run(const AskQuery(tool: AskTool.expenseTotal, account: 'bkash')),
        ).amountMinor,
        34500,
      );
      expect(
        as<MoneyTotal>(
          run(const AskQuery(tool: AskTool.expenseTotal, account: 'cash')),
        ).amountMinor,
        12000,
      );
    });
    test(
      'a name the user does not have is reported, not answered with zero',
      () {
        final r = run(
          const AskQuery(tool: AskTool.expenseTotal, category: 'Travel'),
        );
        expect(r, isA<UnknownName>());
        expect((r as UnknownName).name, 'Travel');
        expect(
          run(const AskQuery(tool: AskTool.expenseTotal, account: 'rocket')),
          isA<UnknownName>(),
        );
      },
    );
    test('an empty period is a total of zero with a count of zero', () {
      final r = as<MoneyTotal>(
        run(
          const AskQuery(
            tool: AskTool.expenseTotal,
            period: AskPeriod.lastYear,
          ),
        ),
      );
      expect([r.amountMinor, r.count], [0, 0]);
    });
    test('comparing with another period', () {
      final r = as<MoneyTotal>(
        run(
          const AskQuery(
            tool: AskTool.expenseTotal,
            period: AskPeriod.thisMonth,
            compareTo: AskPeriod.lastMonth,
          ),
        ),
      );
      expect([r.amountMinor, r.compareMinor], [46500, 30000]);
      expect(r.compareRange, isNotNull);
    });
    test('income', () {
      expect(
        as<MoneyTotal>(run(const AskQuery(tool: AskTool.incomeTotal)))
            .amountMinor,
        4500000,
      );
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(
              tool: AskTool.incomeTotal,
              period: AskPeriod.thisYear,
            ),
          ),
        ).amountMinor,
        8500000,
      );
    });
    test('income never counts expenses, and expenses never count income', () {
      expect(
        as<MoneyTotal>(
          run(const AskQuery(tool: AskTool.incomeTotal, category: 'Salary')),
        ).count,
        1,
      );
      expect(
        run(const AskQuery(tool: AskTool.incomeTotal, category: 'Food')),
        isA<UnknownName>(),
      );
    });
    test('transfers are not spending; the transfer total counts the outgoing side once', () {
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(
              tool: AskTool.expenseTotal,
              period: AskPeriod.thisMonth,
            ),
          ),
        ).count,
        4,
      );
      final r = as<MoneyTotal>(
        run(const AskQuery(tool: AskTool.transferTotal)),
      );
      expect([r.amountMinor, r.count], [100000, 1]);
    });
    test('cash flow', () {
      final r = as<CashflowResult>(run(const AskQuery(tool: AskTool.cashflow)));
      expect(
        [r.incomeMinor, r.expenseMinor, r.netMinor, r.spentPercent],
        [4500000, 46500, 4453500, 1],
      );
      final none = as<CashflowResult>(
        run(const AskQuery(tool: AskTool.cashflow, period: AskPeriod.lastYear)),
      );
      expect(none.spentPercent, isNull);
    });
    test('the day boundary follows the user\'s clock', () {
      // 23:30 in Dhaka on the 12th is 17:30 UTC; it still counts for the 12th.
      final late = [
        tx(
          TransactionType.expense,
          'a1',
          'c-food',
          700,
          DateTime.utc(2026, 12, 12, 17, 30),
        ),
      ];
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(
              tool: AskTool.expenseTotal,
              period: AskPeriod.yesterday,
            ),
            d: data(t: late),
          ),
        ).amountMinor,
        700,
      );
      // 00:30 on the 13th in Dhaka is 18:30 UTC on the 12th: it counts for today.
      final after = [
        tx(
          TransactionType.expense,
          'a1',
          'c-food',
          900,
          DateTime.utc(2026, 12, 12, 18, 30),
        ),
      ];
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(tool: AskTool.expenseTotal, period: AskPeriod.today),
            d: data(t: after),
          ),
        ).amountMinor,
        900,
      );
    });
  });

  group('breakdowns, lists, averages, balances', () {
    test('by category, biggest first', () {
      final r = as<BreakdownResult>(
        run(
          const AskQuery(
            tool: AskTool.expenseBreakdown,
            groupBy: AskGroup.category,
          ),
        ),
      );
      expect(
        r.rows.map((e) => e.value),
        [33000, 12000, 1500].sublist(0, 3).where((_) => true).toList()
          ..sort((a, b) => b.compareTo(a)),
      );
      expect(r.rows.first.category!.systemKey, 'food');
      expect(r.total, 46500);
      expect(r.isTime, isFalse);
    });
    test('by day and by account', () {
      final d = as<BreakdownResult>(
        run(
          const AskQuery(tool: AskTool.expenseBreakdown, groupBy: AskGroup.day),
        ),
      );
      expect(d.rows.first.value, 26500);
      expect(d.rows.first.day, const CalendarDay(2026, 12, 13));
      final a = as<BreakdownResult>(
        run(
          const AskQuery(
            tool: AskTool.expenseBreakdown,
            groupBy: AskGroup.account,
          ),
        ),
      );
      expect(a.rows.map((e) => e.account!.name), ['bKash', 'Wallet']);
    });
    test('nothing to break down', () {
      expect(
        run(
          const AskQuery(
            tool: AskTool.expenseBreakdown,
            period: AskPeriod.lastYear,
          ),
        ),
        isA<NoRecords>(),
      );
    });
    test('biggest and latest', () {
      var r = as<TransactionsResult>(
        run(
          const AskQuery(
            tool: AskTool.transactions,
            sort: AskSort.largest,
            limit: 1,
          ),
        ),
      );
      expect(r.items.single.amountMinor, 25000);
      r = as<TransactionsResult>(
        run(
          const AskQuery(
            tool: AskTool.transactions,
            sort: AskSort.latest,
            limit: 2,
            period: AskPeriod.allTime,
          ),
        ),
      );
      expect(r.items.length, 2);
      expect(
        r.items.first.occurredAt.isAfter(r.items.last.occurredAt) ||
            r.items.first.occurredAt == r.items.last.occurredAt,
        isTrue,
      );
      expect(r.categories['c-food'], isNotNull);
    });
    test('the default number of rows is five', () {
      final r = as<TransactionsResult>(
        run(
          const AskQuery(
            tool: AskTool.transactions,
            sort: AskSort.latest,
            period: AskPeriod.allTime,
          ),
        ),
      );
      expect(r.items.length, 5);
    });
    test('average per day, week and month', () {
      // This month so far: 13 days, 46500 in all.
      expect(
        as<MoneyAverage>(run(const AskQuery(tool: AskTool.averageExpense)))
            .averageMinor,
        (46500 / 13).round(),
      );
      expect(
        as<MoneyAverage>(
          run(const AskQuery(tool: AskTool.averageExpense, per: AskPer.week)),
        ).averageMinor,
        (46500 * 7 / 13).round(),
      );
      expect(
        as<MoneyAverage>(
          run(const AskQuery(tool: AskTool.averageExpense, per: AskPer.month)),
        ).averageMinor,
        (46500 * 30 / 13).round(),
      );
      expect(
        run(
          const AskQuery(
            tool: AskTool.averageExpense,
            period: AskPeriod.lastYear,
          ),
        ),
        isA<NoRecords>(),
      );
    });
    test(
      'balances: opening plus every movement, archived accounts left out',
      () {
        final r = as<BalanceResult>(
          run(const AskQuery(tool: AskTool.accountBalance)),
        );
        final byName = {for (final e in r.rows) e.account.name: e.balanceMinor};
        expect(byName, {
          'bKash':
              100000 - 25000 - 8000 - 1500 - 30000 + 4500000 + 4000000 - 100000,
          'Wallet': 5000 - 12000 + 100000,
        });
      },
    );
    test('the balance of one account', () {
      final r = as<BalanceResult>(
        run(const AskQuery(tool: AskTool.accountBalance, account: 'cash')),
      );
      expect(r.rows.single.account.name, 'Wallet');
      expect(
        run(const AskQuery(tool: AskTool.accountBalance, account: 'rocket')),
        isA<UnknownName>(),
      );
    });
  });

  group('time', () {
    test('total, by category, by topic, weekends', () {
      expect(
        as<TimeTotal>(run(const AskQuery(tool: AskTool.timeTotal))).minutes,
        120 + 480 + 60 + 90,
      );
      expect(
        as<TimeTotal>(
          run(const AskQuery(tool: AskTool.timeTotal, category: 'Learning')),
        ).minutes,
        210,
      );
      expect(
        as<TimeTotal>(
          run(
            const AskQuery(
              tool: AskTool.timeTotal,
              category: 'Work',
              period: AskPeriod.thisWeek,
            ),
          ),
        ).minutes,
        480,
      );
      expect(
        as<TimeTotal>(
          run(const AskQuery(tool: AskTool.timeTotal, topic: 'math')),
        ).minutes,
        210,
      );
      expect(
        as<TimeTotal>(
          run(const AskQuery(tool: AskTool.timeTotal, weekendOnly: true)),
        ).minutes,
        60,
      );
      expect(
        run(const AskQuery(tool: AskTool.timeTotal, category: 'Gardening')),
        isA<UnknownName>(),
      );
    });
    test('comparing two periods', () {
      final r = as<TimeTotal>(
        run(
          const AskQuery(
            tool: AskTool.timeTotal,
            category: 'Learning',
            period: AskPeriod.thisMonth,
            compareTo: AskPeriod.lastMonth,
          ),
        ),
      );
      expect([r.minutes, r.compareMinutes], [210, 200]);
    });
    test('breakdowns', () {
      final c = as<BreakdownResult>(
        run(
          const AskQuery(
            tool: AskTool.timeBreakdown,
            groupBy: AskGroup.category,
          ),
        ),
      );
      expect(c.rows.map((e) => e.value), [540, 210]);
      expect(c.isTime, isTrue);
      expect(c.rows.first.activity!.systemKey, 'work');
      final t = as<BreakdownResult>(
        run(
          const AskQuery(tool: AskTool.timeBreakdown, groupBy: AskGroup.topic),
        ),
      );
      expect(t.rows.first.label, isIn(['Math', '']));
      final d = as<BreakdownResult>(
        run(const AskQuery(tool: AskTool.timeBreakdown, groupBy: AskGroup.day)),
      );
      expect(d.rows.first.value, 600);
      expect(
        run(
          const AskQuery(
            tool: AskTool.timeBreakdown,
            period: AskPeriod.lastYear,
          ),
        ),
        isA<NoRecords>(),
      );
    });
    test('each activity lists its topics, largest first', () {
      final r = as<BreakdownResult>(
        run(
          const AskQuery(
            tool: AskTool.timeBreakdown,
            period: AskPeriod.allTime,
          ),
        ),
      );
      for (final row in r.rows) {
        if (row.parts.isEmpty) continue;
        final values = [for (final p in row.parts) p.value];
        expect(values, [...values]..sort((a, b) => b.compareTo(a)));
        // The topics add up to the activity, time without one included.
        expect(values.fold(0, (a, b) => a + b), row.value);
      }
      final study = r.rows.singleWhere((e) => e.parts.isNotEmpty);
      expect(study.parts.map((p) => p.label), ['Math', 'Art']);
    });
    test('latest and longest entries', () {
      var r = as<TimeEntriesResult>(
        run(
          const AskQuery(
            tool: AskTool.timeEntries,
            sort: AskSort.latest,
            limit: 1,
            period: AskPeriod.allTime,
          ),
        ),
      );
      expect(r.entries.single.day, const CalendarDay(2026, 12, 13));
      r = as<TimeEntriesResult>(
        run(
          const AskQuery(
            tool: AskTool.timeEntries,
            sort: AskSort.longest,
            limit: 1,
          ),
        ),
      );
      expect(r.entries.single.minutes, 480);
      expect(r.activities['k-work'], isNotNull);
    });
    test('average per day', () {
      expect(
        as<TimeAverage>(run(const AskQuery(tool: AskTool.averageTime)))
            .averageMinutes,
        (750 / 13).round(),
      );
      expect(
        run(
          const AskQuery(tool: AskTool.averageTime, period: AskPeriod.lastYear),
        ),
        isA<NoRecords>(),
      );
    });
  });

  group('health', () {
    test('sleep: total, average, shortest night with its day', () {
      var r = as<SleepResult>(
        run(
          const AskQuery(
            tool: AskTool.sleepStats,
            period: AskPeriod.last7Days,
            agg: AskAgg.total,
          ),
        ),
      );
      expect([r.minutes, r.nights], [420 + 330, 2]);
      r = as<SleepResult>(
        run(
          const AskQuery(
            tool: AskTool.sleepStats,
            period: AskPeriod.last7Days,
            agg: AskAgg.avg,
          ),
        ),
      );
      expect(r.minutes, 375);
      r = as<SleepResult>(
        run(
          const AskQuery(
            tool: AskTool.sleepStats,
            period: AskPeriod.last7Days,
            agg: AskAgg.min,
          ),
        ),
      );
      expect([r.minutes, r.night], [330, const CalendarDay(2026, 12, 13)]);
      expect(
        run(
          const AskQuery(tool: AskTool.sleepStats, period: AskPeriod.lastYear),
        ),
        isA<NoRecords>(),
      );
    });
    test('blood pressure: latest, average, highest, lowest, count, trend', () {
      StatResult bp(AskAgg a) => as<StatResult>(
        run(
          AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.bp,
            agg: a,
            period: AskPeriod.thisMonth,
          ),
        ),
      );
      expect([bp(AskAgg.latest).value, bp(AskAgg.latest).second], [140, 90]);
      expect([bp(AskAgg.avg).value, bp(AskAgg.avg).second], [130, 85]);
      expect([bp(AskAgg.max).value, bp(AskAgg.max).second], [140, 90]);
      expect([bp(AskAgg.min).value, bp(AskAgg.min).second], [120, 80]);
      expect(bp(AskAgg.count).value, 3);
      expect([bp(AskAgg.trend).change, bp(AskAgg.trend).value], [10, 140]);
      expect(bp(AskAgg.latest).unit, 'mmHg');
    });
    test(
      'glucose in one unit, fasting only, and mixed units are converted',
      () {
        StatResult g(AskAgg a, {String? context}) => as<StatResult>(
          run(
            AskQuery(
              tool: AskTool.metricStats,
              metric: AskMetric.glucose,
              agg: a,
              context: context,
              period: AskPeriod.thisMonth,
            ),
          ),
        );
        // The latest reading is in mg/dL, so everything is shown in mg/dL.
        expect(g(AskAgg.latest).value, 126);
        expect(g(AskAgg.latest).unit, 'mg/dL');
        // Fasting readings: one reading, 6.00 mmol/L.
        expect(g(AskAgg.latest, context: 'fasting').value, 6);
        expect(g(AskAgg.latest, context: 'fasting').unit, 'mmol/L');
        expect(g(AskAgg.max).value, closeTo(7.2 * 18, 0.001));
      },
    );
    test('weight and its change', () {
      final w = as<StatResult>(
        run(
          const AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.weight,
            agg: AskAgg.trend,
            period: AskPeriod.thisMonth,
          ),
        ),
      );
      expect([w.value, w.change], [70.5, closeTo(-1.5, 0.0001)]);
      expect(w.unit, 'kg');
      expect(
        as<StatResult>(
          run(
            const AskQuery(
              tool: AskTool.metricStats,
              metric: AskMetric.weight,
              agg: AskAgg.latest,
              period: AskPeriod.allTime,
            ),
          ),
        ).value,
        70.5,
      );
    });
    test('nothing recorded is "no records", never zero', () {
      expect(
        run(
          const AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.heartRate,
            agg: AskAgg.latest,
            period: AskPeriod.allTime,
          ),
        ),
        isA<NoRecords>(),
      );
      expect(
        run(
          const AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.bp,
            agg: AskAgg.avg,
            period: AskPeriod.lastYear,
          ),
        ),
        isA<NoRecords>(),
      );
      expect(
        run(
          const AskQuery(
            tool: AskTool.metricStats,
            metric: AskMetric.glucose,
            agg: AskAgg.avg,
            context: 'fasting',
            period: AskPeriod.lastYear,
          ),
        ),
        isA<NoRecords>(),
      );
    });
    test('exercise: minutes, active days, kilometres', () {
      final r = as<ExerciseResult>(
        run(
          const AskQuery(
            tool: AskTool.exerciseSummary,
            metric: AskMetric.duration,
            period: AskPeriod.last7Days,
          ),
        ),
      );
      expect([r.minutes, r.activeDays, r.distanceKm], [90, 2, 4.5]);
      expect(
        run(
          const AskQuery(
            tool: AskTool.exerciseSummary,
            metric: AskMetric.calories,
            period: AskPeriod.last7Days,
          ),
        ),
        isA<UnsupportedResult>(),
      );
      expect(
        run(
          const AskQuery(
            tool: AskTool.exerciseSummary,
            period: AskPeriod.lastYear,
          ),
        ),
        isA<NoRecords>(),
      );
    });
    test('a list of readings, newest first', () {
      final r = as<HealthRecordsResult>(
        run(
          const AskQuery(
            tool: AskTool.healthRecords,
            metric: AskMetric.bp,
            period: AskPeriod.thisMonth,
          ),
        ),
      );
      expect(r.records.map((e) => e.id), ['b3', 'b2', 'b1']);
      expect(
        run(
          const AskQuery(tool: AskTool.healthRecords, metric: AskMetric.steps),
        ),
        isA<UnsupportedResult>(),
      );
    });
  });

  group('names and edges', () {
    test('an account is found by part of its name', () {
      final named = [
        Account(
          id: 'a9',
          name: 'My bKash wallet',
          type: AccountType.mobile,
          currency: Currencies.bdt,
          openingBalanceMinor: 0,
          archived: false,
          sortOrder: 0,
        ),
      ];
      final d = AskData(
        transactions: [
          tx(TransactionType.expense, 'a9', 'c-food', 700, noon(12, 13)),
        ],
        accounts: named,
        categories: categories,
        timeEntries: const [],
        activities: activities,
        health: const [],
        clock: clock,
        weekStart: DateTime.saturday,
        currency: Currencies.bdt,
      );
      expect(
        as<MoneyTotal>(
          run(
            const AskQuery(tool: AskTool.expenseTotal, account: 'bkash'),
            d: d,
          ),
        ).amountMinor,
        700,
      );
    });

    test('"cash" is not guessed when there are two cash accounts', () {
      final two = [
        Account(
          id: 'c1',
          name: 'Wallet',
          type: AccountType.cash,
          currency: Currencies.bdt,
          openingBalanceMinor: 0,
          archived: false,
          sortOrder: 0,
        ),
        Account(
          id: 'c2',
          name: 'Drawer',
          type: AccountType.cash,
          currency: Currencies.bdt,
          openingBalanceMinor: 0,
          archived: false,
          sortOrder: 1,
        ),
      ];
      final d = AskData(
        transactions: const [],
        accounts: two,
        categories: categories,
        timeEntries: const [],
        activities: activities,
        health: const [],
        clock: clock,
        weekStart: DateTime.saturday,
        currency: Currencies.bdt,
      );
      expect(
        run(
          const AskQuery(tool: AskTool.expenseTotal, account: 'cash'),
          d: d,
        ),
        isA<UnknownName>(),
      );
    });

    test('weekend means Friday and Saturday', () {
      final d = AskData(
        transactions: const [],
        accounts: accounts,
        categories: categories,
        activities: activities,
        health: const [],
        timeEntries: [
          te('k-work', 60, 12, 11), // Friday
          te('k-work', 30, 12, 12), // Saturday
          te('k-work', 15, 12, 10), // Thursday
          te('k-work', 5, 12, 13), // Sunday
        ],
        clock: clock,
        weekStart: DateTime.saturday,
        currency: Currencies.bdt,
      );
      expect(
        as<TimeTotal>(
          run(const AskQuery(tool: AskTool.timeTotal, weekendOnly: true), d: d),
        ).minutes,
        90,
      );
    });

    test('the share of income spent is rounded, not cut', () {
      final d = AskData(
        transactions: [
          tx(TransactionType.income, 'a1', 'c-salary', 300, noon(12, 2)),
          tx(TransactionType.expense, 'a1', 'c-food', 200, noon(12, 3)),
        ],
        accounts: accounts,
        categories: categories,
        timeEntries: const [],
        activities: activities,
        health: const [],
        clock: clock,
        weekStart: DateTime.saturday,
        currency: Currencies.bdt,
      );
      expect(
        as<CashflowResult>(run(const AskQuery(tool: AskTool.cashflow), d: d))
            .spentPercent,
        67,
      );
    });
  });

  test('what is not built yet or not kept is "unsupported"', () {
    for (final t in [
      AskTool.budgetStatus,
      AskTool.goalProgress,
      AskTool.medicationAdherence,
      AskTool.unsupported,
    ]) {
      expect(run(AskQuery(tool: t)), isA<UnsupportedResult>());
    }
  });

  test('every result carries the days it covers', () {
    final r = run(
      const AskQuery(tool: AskTool.expenseTotal, period: AskPeriod.thisWeek),
    );
    expect(
      r.range,
      DayRange(
        const CalendarDay(2026, 12, 12),
        const CalendarDay(2026, 12, 13),
      ),
    );
  });
}
